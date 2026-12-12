# Useful packages

Library (`/p/`) packages worth knowing before you write your own. Each path was checked in the gno monorepo `examples/` folder and against Onyx with `gnokey query vm/qpkgmeta_json` on 2026-12-08. For the packages marked live, the on-chain source matched the monorepo copy.

## The table

| Package | What it gives you | Onyx |
|---|---|---|
| `gno.land/p/nt/avl/v0` | `avl.Tree`: sorted string-keyed map, cheap to store; `Set`, `Get`, `Has`, `Remove`, `Iterate`, `IterateByOffset` | live |
| `gno.land/p/nt/avl/pager/v0` | Splits an avl tree into pages and reads `?page=` and `?size=` from a Render path | live |
| `gno.land/p/nt/avl/rotree/v0` | Read-only wrapper to expose a tree to other realms | live |
| `gno.land/p/nt/bptree/v0` | B+ tree with the same API as avl; fewer, larger nodes | live |
| `gno.land/p/moul/addrset/v0` | Set of addresses: `Add`, `Has`, `Remove`, `Size`, iterate | live |
| `gno.land/p/nt/addrset/v0` | Same idea, newer copy in the monorepo | **absent** |
| `gno.land/p/nt/seqid/v0` | `seqid.ID` counter; `Next().String()` gives sortable keys like `0000001` | live |
| `gno.land/p/nt/ufmt/v0` | Small `fmt`: `Sprintf`, `Sprint`, `Errorf`, `Println` | live |
| `gno.land/p/nt/ownable/v0` | Single owner: `NewWithAddress`, `AssertOwnedBy`, `TransferOwnership` | live |
| `gno.land/p/nt/ownable/exts/authorizable/v0` | Owner plus a list of authorized addresses | live |
| `gno.land/p/moul/authz/v0` | Swappable authority: a member list or another contract approves privileged actions | live |
| `gno.land/p/nt/grc20/v0` | Fungible token (ERC-20 style): `NewToken`, ledger, tellers. How to use both: [[tokens]] | live |
| `gno.land/p/nt/grc721/v0` | NFT (ERC-721 style); metadata, royalty, enumerable extensions in sibling folders | live |
| `gno.land/p/nt/treasury/v0` | Treasury holding coins and GRC20 tokens, with payment history | live |
| `gno.land/p/nt/mux/v0` | Router for `Render`: `HandleFunc("posts/{id}", ...)`, `GetVar("id")` | live |
| `gno.land/p/moul/realmpath/v0` | Parses a Render path into parts and query values | live |
| `gno.land/p/moul/md/v0` | Markdown builders: `H2`, `Bold`, `Link`, `BulletList`, `CodeBlock` | live |
| `gno.land/p/moul/mdtable/v0` | Builds a Markdown table row by row | live |
| `gno.land/p/nt/mdalert/v0` | gnoweb alert boxes: `Info`, `Tip`, `Warning`, `Caution`, `Success`, `Note` | live |
| `gno.land/p/nt/markdown/sanitize/v0` | Escapes user text before you put it in Markdown: `InlineText`, `TableCell`, `URL` | live |
| `gno.land/p/moul/txlink/v0` | `txlink.Call("Fn", "arg", "val")` builds a gnoweb `$help` link that prefills a transaction | live |
| `gno.land/p/moul/helplink/v0` | Same as txlink, plus link titles and a link to the help page | live |
| `gno.land/p/nt/svg/v0` | Draws SVG (rectangles, circles, paths, text) and renders it as an image | live |
| `gno.land/p/moul/fifo/v0` | Fixed-size list that drops the oldest entry; good for "latest 10" | live |
| `gno.land/p/nt/combinederr/v0` | Collects several errors into one | live |
| `gno.land/p/nt/cford32/v0` | Compact, sortable base32 encoding of uint64 IDs | live |
| `gno.land/p/nt/commondao/v0` | DAO toolkit: members, proposals, votes | **absent** |
| `gno.land/p/nt/uassert/v0` | Test assertions that keep going: `Equal`, `True`, `AbortsWithMessage` | live |
| `gno.land/p/nt/urequire/v0` | Same assertions, but stop the test on failure | live |
| `gno.land/p/nt/testutils/v0` | `TestAddress("alice")` makes a stable fake address for tests | live |

**Docs pages with the traps:** [[gno.land/p/nt/avl/v0]] · [[gno.land/p/nt/seqid/v0]] · [[gno.land/p/moul/txlink/v0]] · [[gno.land/p/nt/ufmt/v0]]. Using another package? Its page is at the same kind of address: write what you learned.

**Absent means you cannot import it.** `gno test` and `gno lint` download `gno.land/...` imports from `https://rpc.gno.land:443` (mainnet) into `~/.config/gno/pkg/mod`, so an absent package fails locally with `.../pkg/mod/gno.land/p/nt/addrset/v0: no such file or directory`. Use the live alternative (for addresses, `p/moul/addrset/v0`).

Mainnet gave the same answers for every path above. Two others differ: `p/moul/ulist/v0` and `p/moul/typeutil/v0` are live on mainnet but absent on Onyx. They pass `gno test` locally, then a realm importing them cannot be approved on Onyx. Check imports against the chain you deploy to:

```bash
gnokey query vm/qpkgmeta_json -data gno.land/p/moul/ulist/v0 \
  -remote https://rpc.onyx.testnets.gno.land:443
```

## Several of them together

A tested message board (`gno test` and `gno lint` pass):

```go
package board

import (
	"gno.land/p/moul/addrset/v0"
	"gno.land/p/moul/txlink/v0"
	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/mdalert/v0"
	"gno.land/p/nt/ownable/v0"
	"gno.land/p/nt/seqid/v0"
	"gno.land/p/nt/ufmt/v0"
)

var (
	posts   avl.Tree // seqid key -> string
	nextID  seqid.ID
	authors addrset.Set
	owner   = ownable.NewWithAddress("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5") // gnodev's test1 key, whose mnemonic is public: put YOUR address here
	closed  bool
)

func Post(cur realm, text string) string {
	if closed {
		panic("board is closed")
	}
	id := nextID.Next()
	posts.Set(id.String(), text)
	authors.Add(cur.Previous().Address())
	return id.String()
}

func Close(cur realm) {
	owner.AssertOwnedBy(cur.Previous().Address())
	closed = true
}

func Render(path string) string {
	out := ufmt.Sprintf("%d posts by %d authors. ", posts.Size(), authors.Size())
	out += "[Post](" + txlink.Call("Post") + ")"
	if closed {
		out += mdalert.Warning("Closed", "This board takes no new posts.")
	}
	posts.ReverseIterate("", "", func(key string, value any) bool {
		out += ufmt.Sprintf(" | %s: %s", key, value.(string))
		return false
	})
	return out
}
```

Notes:

- Zero values work: `avl.Tree`, `seqid.ID` and `addrset.Set` need no constructor.
- `AssertOwnedBy` panics with `ownable: caller is not owner`.
- Store text you got from users through `sanitize` before rendering it; see [[realm-security]].
- In `/p/` code, methods that need the caller take `(_ int, rlm realm, ...)` instead of a leading `cur realm`, because packages cannot declare crossing functions. Call them as `owner.TransferOwnership(0, cur, newOwner)`.

See also: [[storing-data]] · [[render-patterns]] · [[testing-realms]] · [[realm-security]]
