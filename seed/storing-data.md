# Storing data in a realm

How a realm keeps data between transactions, which structure to use, and what the bytes cost. Checked against gno v1.8.1.

## TL;DR

- Package-level variables of a realm are saved automatically at the end of every transaction that changes them. No database, no `save()` call.
- Use `avl.Tree` (`gno.land/p/nt/avl/v0`) for anything that grows. Use a `map` or slice only for small, bounded data.
- Every byte you add locks a **storage deposit**: 100 ugnot per byte on Onyx (1 GNOT per 10 KB). Freeing bytes refunds it.

## Example: posts by id, with pages

```go
package posts

import (
	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/seqid/v0"
)

type Post struct {
	ID     seqid.ID
	Author address
	Body   string
}

const (
	maxBody  = 280 // cap what one call can store
	pageSize = 10
)

var (
	lastID   seqid.ID
	posts    avl.Tree // id.String() -> *Post (the record, stored once)
	byAuthor avl.Tree // author + "/" + id.String() -> id.String() (key only)
)

func Add(cur realm, body string) string {
	if body == "" || len(body) > maxBody {
		panic("body must be 1 to 280 bytes")
	}
	p := &Post{ID: lastID.Next(), Author: cur.Previous().Address(), Body: body}
	id := p.ID.String() // 7 chars, sorts in numeric order
	posts.Set(id, p)
	byAuthor.Set(p.Author.String()+"/"+id, id)
	return id
}

func Edit(cur realm, id, body string) {
	p, ok := posts.Get(id).(*Post)
	if !ok {
		panic("no such post")
	}
	if p.Author != cur.Previous().Address() {
		panic("not your post")
	}
	p.Body = body // a pointer: no need to Set it again
}

// Page returns copies of page n (from 1), newest first. Never return the
// stored *Post: a caller could change it through its methods (see realm-security).
func Page(n int) []Post {
	var out []Post
	posts.ReverseIterateByOffset((n-1)*pageSize, pageSize, func(_ string, v any) bool {
		out = append(out, *v.(*Post))
		return false // false = keep going
	})
	return out
}

// ByAuthor scans the keys "author/..." only.
func ByAuthor(author address) []string {
	start := author.String() + "/"
	end := author.String() + "0" // '0' is the byte after '/'
	var ids []string
	byAuthor.Iterate(start, end, func(_ string, v any) bool {
		ids = append(ids, v.(string))
		return len(ids) >= 50 // true = stop
	})
	return ids
}
```

Tested with `gno test` (12 posts by one user, 1 by another, pages of 10 and 3, an edit) and `gno lint`.

## What gets saved

At the end of a transaction the VM saves every value reachable from a package-level variable that the transaction created or changed. Values nothing points to any more are deleted, and their bytes count as freed. Local variables are never saved.

**Pointers vs values.** `avl.Tree` values are `any`. Store a `*Post` and `Get` gives you the stored object: change a field and it is saved. Store a `Post` and `Get` gives you a copy: you must `Set` it again after changing it.

**Store once.** Keep the record in one tree and let other indexes hold only its key, as `byAuthor` does above. A second full copy costs a second deposit.

## Which structure

| Structure | Good for | Watch out |
|---|---|---|
| `avl.Tree` | anything that grows; sorted keys, range scans, pages | about 2 KB per entry; values need a type assertion |
| `map` | small, bounded sets (under about 250 entries) | one object: changing one entry re-saves all of it |
| slice | short lists | its elements live in one array object, so it is loaded whole |
| `bptree.BPTree` (`gno.land/p/nt/bptree/v0`) | large sorted indexes | same methods as `avl.Tree`, many entries per stored node |
| `addrset.Set` (`gno.land/p/moul/addrset/v0`; the `p/nt` copy is not on Onyx) | a set of addresses (members, allowlist) | AVL-backed: about 2 KB per address; the zero value is ready to use |
| `seqid.ID` (`gno.land/p/nt/seqid/v0`) | increasing ids that sort correctly as tree keys | use `.String()` (7 chars) or `.Binary()` (8 bytes) as the key |

The map and `avl.Tree` figures come from [Effective Gno](https://github.com/gnolang/gno/blob/master/docs/resources/effective-gno.md#prefer-avltree-over-map-for-scalable-storage): a map is cheaper in bytes (153 vs 2,029 per entry) but its updates cost O(n), and it loses to the tree past roughly 250 entries. The `p/nt/addrset` doc says its B+ tree stores about 0.9 KB per address, but that package is not deployed; the AVL-backed `p/moul/addrset` you can import costs about 2 KB.

So a tree is not free for small data. [costcard](https://github.com/cyberhooman/costcard), another Gno Tavern build, measured a guestbook moved from a slice to an `avl.Tree`: with 30 signatures, each new one locked 0.2025 GNOT instead of 0.0092, and its gas grew 26 times faster. If a list stays short and is always read whole, a slice is cheaper; measure your own calls with `-simulate only` before you choose.

## avl.Tree in one table

| Method | Returns |
|---|---|
| `Set(key, value)` | `updated bool` (true if the key already existed) |
| `Get(key)` | one value, `nil` if absent |
| `Has(key)` | `bool` |
| `Remove(key)` | `value, removed bool` |
| `Size()` | `int` |
| `Iterate(start, end, cb)` | keys in `[start, end)`, ascending; `""` means no bound |
| `ReverseIterate(start, end, cb)` | descending; here both bounds are inclusive |
| `IterateByOffset(offset, count, cb)` | `count` entries after skipping `offset` |
| `ReverseIterateByOffset(offset, count, cb)` | the same from the end: newest first with seqid keys |

The callback is `func(key string, value any) bool`; return `true` to stop. Because `Get` returns one value, write `p, ok := tree.Get(k).(*Post)` to test and convert at once. The zero `avl.Tree` is ready to use.

**Composite keys** such as `owner + "/" + id` keep one owner's entries next to each other, so a range scan from `owner/` to `owner0` reads only them. Use fixed-width or seqid parts so they sort in the order you want.

## What it costs

- Each message that adds bytes locks `bytes × 100 ugnot` from the signer; `gnokey` prints it as `STORAGE DELTA` and `STORAGE FEE`.
- A message that frees bytes refunds deposit to **its signer**, whoever paid it originally, on Onyx and mainnet ([storage-deposit.md](https://github.com/gnolang/gno/blob/master/docs/resources/storage-deposit.md)). Package source can never be freed.
- Without `-max-deposit`, one message may lock at most the chain's `default_deposit`: 100000000ugnot (1 MB) on Onyx.
- A new key in an `avl.Tree` is not small. Measured on a gno 1.9 chain, adding one key with a `bool` value stores about 2 KB (0.2 GNOT): the node, the pointer to it and the parents that change. Short entries that are read together are far cheaper as one string or slice under one key: this wiki's backlink index went from 2 KB per link to the length of a page name.
- Read the price and a realm's totals:

```bash
gnokey query params/vm:p:storage_price -remote https://rpc.onyx.testnets.gno.land:443
gnokey query vm/qstorage -data gno.land/r/nym-zhenyan030/lorekeeper -remote https://rpc.onyx.testnets.gno.land:443
```

The second prints `storage: <bytes>, deposit: <ugnot>`.

## What loops cost

Text-heavy realms spend most of their gas reading strings, and how the loop is written decides the bill. Measured with gno 1.8 and 1.9, one pass over a 14 KB string:

| Loop | Gas |
|---|---|
| `for i, c := range s` with one comparison | 12M |
| `for i := 0; i < len(s); i++` with one comparison | 62M |
| `strings.IndexByte`, `strings.Index`, `strings.Count` | 62M |
| `strings.Split` on the line break, to get the lines | 128M |

Walk a long text once with `range`, and keep the `strings` functions for short pieces. Comparing two whole strings with `==` runs natively and is cheap: a binary search over `a[:n] == b[:n]` finds a common prefix cheaply. This wiki's largest page cost 362M gas to save before its scans were rewritten this way, and 96M after.

## Keep state small

- Cap every input (`maxBody` above) and every list a user can grow.
- Compute at write time what you would otherwise recompute on every read (a count, a total), and store only that result.
- Store ids, not copies. Do not store what you can derive.
- Paginate reads: never iterate a whole tree in `Render`.
- Give users a way to delete their own data; it returns the deposit. It returns it to whoever calls the delete, so let only the account that stored the data delete it ([[realm-security]], rule 14).

See also: [[render-patterns]] · [[realm-security]] · [[useful-packages]] · [[onyx-onboarding]]
