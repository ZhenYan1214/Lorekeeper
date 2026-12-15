# Realm security checklist

The bugs hackathon realms ship most often, each with its fix. Checked against gno v1.8.1. The long version is the official [Gno Security Guide](https://github.com/gnolang/gno/blob/master/docs/resources/gno-security-guide.md); read its section 8 checklist before you deploy.

## The checklist

1. **Authorize with `cur.Previous().Address()`.** Bug: checking `unsafe.OriginCaller()`. That is the account that signed the transaction, so any realm the user calls can call you in their name. Fix: compare `cur.Previous().Address()`, the direct caller. Do not use `unsafe.PreviousRealm()` either: in a helper without `cur` it names whoever crossed into the nearest crossing function, not your caller. And never declare an interface method that takes `cur realm`; pass the caller's `address` instead.
2. **Every exported crossing function is public.** Users call it with `gnokey maketx call`, other realms with `cross(cur)`, scripts with `maketx run`. Exported functions without `cur` can be called by other realms and scripts too, and if one writes your state, any realm can change it with no caller you could check. Bug: taking an `address` parameter as "who I am", or a `func Inc()` that writes. Fix: every exported function that writes state takes `cur realm` and checks `cur.Previous()`.
3. **A `realm` value someone hands you is not proof.** If a function takes a realm as a later parameter (`func F(x int, rlm realm)`), call `rlm.IsCurrent()` before reading `rlm.Previous()`. Your own `cur` needs no check: the VM already guarantees it, and the interrealm v2 spec ([gno-interrealm-v2.md](https://github.com/gnolang/gno/blob/master/docs/resources/gno-interrealm-v2.md), §5.2) says a check on your own `cur` proves nothing. Derive the caller from `cur.Previous()`.
4. **Bound every input.** Bug: no limit on text length or entry count, so anyone can fill your storage. Fix: cap lengths and cap entries per caller. Storage is not free for the writer either: every byte stored locks a deposit from whoever signs the transaction.
5. **Keep `Render` bounded.** Bug: a loop over a list that users can grow. `Render` runs as a query with a gas limit set by each node, so one day the page stops loading. Fix: paginate with `avl.Tree.IterateByOffset` (see [[render-patterns]]); do counting and sorting at write time.
6. **Check payments the safe way.** `unsafe.OriginSend()` reports the coins attached to the transaction, not coins your realm received: a `maketx run` script can spend them before calling you. Fix: require `cur.Previous().IsUserCall()` (not `IsUser()`) next to the amount check. See [effective-gno.md](https://github.com/gnolang/gno/blob/master/docs/resources/effective-gno.md#verifying-inbound-coin-payments) and the `Tip` example in [[testing-realms]].
7. **Use panics for rejection.** A panic aborts the whole transaction and nothing it wrote is saved. A panic raised in another realm's code cannot be caught with `recover()`, even when the function is not a crossing one; a panic from a `p/` package or your own code can (checked with `gno test` on v1.8.1). So validate, panic on bad input, then write.
8. **Return copies, not pointers.** Bug: an exported getter that returns a pointer, slice, map or `*avl.Tree` from your state, or a struct with such a field. Assigning a field through it panics, but calling one of its methods (`tree.Set`, ...) does not: the method runs with your realm's authority and the write is stored. Fix: return values, or build a new slice of copies. A new `[]*T` is not a copy: it holds the same pointers. Neither is `s[:n]`: the caller can reslice it to `s[:cap(s)]`; use `s[:n:n]`.
9. **Never store a `realm` value.** It fails with `cannot persist realm value`. Store `Address()` or `PkgPath()`.
10. **Escape user text in `Render`.** It is Markdown, so a user can add links, images, headings or table columns. Use [`gno.land/p/nt/markdown/sanitize/v0`](https://github.com/gnolang/gno/tree/master/examples/gno.land/p/nt/markdown/sanitize/v0): `InlineText` for link text and headings, `TableCell` for cells, `URL` for link targets (it refuses `javascript:`), `Block` for multi-line bodies. Wrap each string once. If you escape by hand, escape backslashes too: otherwise a user's `\` cancels the backslash you put before `]` or `|`.
11. **Neutralize form tags in user text.** See below.
12. **Do not trust a `Teller` or callback a caller passes in.** A type that embeds `grc20.Teller` passes as one; check `grc20.IsCanonicalTeller(t)` first. Do not call a plain function a caller hands you, not even a bare `func()`: a `/p/` function runs with your realm's authority. Take a crossing callback, `func(cur realm)`, and call it with `cb(cross(cur))`: crossing functions can only be declared in realms, and it runs as the realm that wrote it, as `gno.land/r/gov/dao` does.
13. **Read one balance with `GetCoin(addr, "ugnot")`.** `GetCoins(addr)` reads every denom the address holds, and anyone can send it more, until the call runs out of gas. Exception: when the denom comes from the caller, `GetCoin` panics on a malformed one.
14. **Do not let a stranger free what someone else paid to store.** When a transaction makes your realm's storage smaller, the chain refunds that deposit to the transaction's caller, not to whoever paid it. If anyone can delete or shrink another user's entry, a vandal is paid for it: before this wiki changed its link index, blanking a page with 100 links refunded 21.9 GNOT of its author's deposit to the account that blanked it (measured on a local chain). Fix: let only the payer or an admin free storage; for everyone else, mark the entry as removed and keep its bytes.

The core team keeps the same list, written for AI reviewers: [gno-ai-contract-review.md](https://github.com/gnolang/gno/blob/master/docs/resources/gno-ai-contract-review.md).

## Forms planted in user text

gnoweb turns a `gno-form` tag into a transaction form that calls a function of **your** realm with prefilled values. A visitor with a wallet who clicks the button signs it. So if users can write text that your `Render` shows, they can plant a form that calls `SetAdmin` with their own address.

gnoweb opens a form only when the tag is the first thing on its source line, with only spaces or tabs before it (`tagStartsSourceLine` in [ext_forms.go](https://github.com/gnolang/gno/blob/master/gno.land/pkg/gnoweb/markdown/ext_forms.go)). The fix: on **every** line of user text, if the line, after leading spaces and tabs, starts with `<gno-` or `</gno-` (compare in lower case), replace that `<` with `&lt;`. A space is not enough: gnoweb trims leading spaces before it matches the tag.

Do it on lines inside code fences too. `sanitize.Block` and `sanitize.BlockRich` escape these lines outside fences but leave fenced lines as they are, and what looks like an open fence line by line is not always one to gnoweb's Markdown parser: a fence opened in a list item ends with the item, and a fence line under a raw HTML line such as `<div>` is part of the HTML, not a fence. The gno team knows ([gno#6300](https://github.com/gnolang/gno/issues/6300)) and a fix is in review ([PR #6304](https://github.com/gnolang/gno/pull/6304)), but on gno v1.9.0 gnoweb still draws a working form after either one (checked on a local chain; `BlockRich` for the list, both functions for the HTML line). Until the fix ships, escaping every line yourself costs little and removes the question. Then write a test that saves such text and checks that no line of `Render` output starts with the tag.

## Example

A board with an owner-only setting, bounded posts, a copy-returning getter and escaped output. It passes `gno lint` and an external test that tries each attack.

```go
package board

import (
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/markdown/sanitize/v0"
)

const nl = `
`

var (
	owner  = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5") // gnodev's test1 key, whose mnemonic is public: put YOUR address here
	title  = "Board"
	posts  = avl.NewTree() // id -> *Post
	counts = avl.NewTree() // author -> int
	lastAt = avl.NewTree() // author -> int64 (block height)
)

type Post struct {
	Author address
	Title  string
}

// SetTitle: owner only, checked against the direct caller.
func SetTitle(cur realm, t string) {
	if cur.Previous().Address() != owner {
		panic("only the owner can set the title")
	}
	title = t
}

// AddPost: bounded input, a cap per author, one post per block.
func AddPost(cur realm, id, t string) {
	caller := cur.Previous().Address().String()
	if len(id) == 0 || len(id) > 32 || posts.Has(id) {
		panic("bad or taken id")
	}
	if len(t) == 0 || len(t) > 80 {
		panic("title must be 1 to 80 bytes")
	}
	n := 0
	if v := counts.Get(caller); v != nil {
		n = v.(int)
	}
	if n >= 50 {
		panic("post limit reached")
	}
	h := runtime.ChainHeight()
	if v := lastAt.Get(caller); v != nil && v.(int64) == h {
		panic("one post per block")
	}
	posts.Set(id, &Post{Author: cur.Previous().Address(), Title: t})
	counts.Set(caller, n+1)
	lastAt.Set(caller, h)
}

// GetPost returns a copy, never the stored pointer.
func GetPost(id string) (Post, bool) {
	v := posts.Get(id)
	if v == nil {
		return Post{}, false
	}
	return *v.(*Post), true
}

func Render(path string) string {
	v := posts.Get(path)
	if v == nil {
		return "# " + sanitize.InlineText(title)
	}
	p := v.(*Post)
	return "| Title | Author |" + nl + "|---|---|" + nl +
		"| " + sanitize.TableCell(p.Title) + " | " + p.Author.String() + " |"
}
```

A title of `x | y \| [z](javascript:1)` comes out as one cell with every `|`, `\`, `[` and `(` escaped.

See also: [[testing-realms]] · [[render-patterns]] · [[gnoweb-tags]] · [[interrealm-cheat-sheet]]
