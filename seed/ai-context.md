# Gno for AI assistants: read this first

You are about to write Gno for gno.land. Your training data is probably older than the Gno running on chain today (**v1.8.1** on mainnet `gnoland-1`, **v1.9.0-rc.2** on testnet `onyx-1`), and the API changed: code in the old style does not compile. This page lists the facts models most often get wrong, then one realm that compiles and passes tests on both.

Every rule here was checked with `gno test` on v1.8.1 and v1.9.0. If something on this page fails for you, **Flag** this page with the error message: that is how it stays right.

These rules are not hypothetical. On Onyx, at least 23 deployed packages never went live because they broke one, `v, ok := tree.Get(k)` included: [[onyx-field-report]].

## The rules

1. **There is no `std` package.** `import "std"` fails. Use `chain` (`Emit`, `Coins`, `PackageAddress`), `chain/runtime` (`ChainHeight`, `ChainID`), `chain/runtime/unsafe` (`OriginSend`, `OriginCaller`) and `chain/banker`. `address` and `realm` are built-in types.
2. **A transaction function takes `cur realm` first.** `func Increment(cur realm) int`. Not `crossing()`, not a function without `cur`: users and other realms call it as `pkg.Increment(cross(cur))`.
3. **The caller is `cur.Previous().Address()`.** That is the direct caller: a user, or a realm if a realm called you. Not `std.GetOrigCaller()`, not `runtime.PreviousRealm()` (does not exist), and not `unsafe.OriginCaller()` unless you really mean the signer of the whole transaction.
4. **Library paths end in `/v0`.** `gno.land/p/nt/avl/v0`, `gno.land/p/nt/ufmt/v0`, `gno.land/p/nt/seqid/v0`. `gno.land/p/demo/avl` and `gno.land/p/nt/avl` (without `/v0`) do not exist on chain.
5. **`avl.Tree.Get` returns one value.** `v := tree.Get(k)` is `nil` when the key is missing. `v, ok := tree.Get(k)` does not compile. Write `n, _ := tree.Get(k).(int64)` or test with `tree.Has(k)`.
6. **Coins sent with a call** are `unsafe.OriginSend()` (`chain/runtime/unsafe`), a `chain.Coins`; read the amount with `.AmountOf("ugnot")`.
7. **To send coins**, make a banker with the realm token: `banker.NewBanker(banker.BankerTypeRealmSend, cur)`, then `b.SendCoins(cur.Address(), to, chain.Coins{{"ugnot", n}})`. For one balance, `banker.NewReadonlyBanker().GetCoin(addr, "ugnot")`, not `GetCoins(addr).AmountOf(...)`: anyone can send an address new denoms and make `GetCoins` cost more gas.
8. **Block height** is `runtime.ChainHeight()` (`int64`). A package-level `var start = runtime.ChainHeight()` records the height at which the package went live: on Onyx and mainnet, when the approver enabled it, which is after your `addpkg`.
9. **Events**: `chain.Emit("Name", "key1", value1, "key2", value2)`, all strings.
10. **No goroutines, no generics (in any package), no `fmt` outside tests.** Use `strconv` or `gno.land/p/nt/ufmt/v0`. Maps iterate deterministically, in insertion order (the official docs still advise not to rely on that order in `Render` output), but for a collection that grows use `avl.Tree`: a map write re-saves the whole map, while the tree loads only the nodes it touches and iterates in key order.
11. **Only `panic` rolls back.** Returning an `error` from a crossing function keeps every state change made before it: check first, then write, or panic.
12. **`Render(path string) string` returns Markdown** and runs as a free query with a gas cap: paginate, do not loop over everything users can add.
13. **Write the owner as a constant, and fill it in yourself.** `owner = cur.Previous().Address()` inside `init` is the deployer on chain but the empty address under `gno test`, so no test can act as the owner. ([effective-gno](https://github.com/gnolang/gno/blob/master/docs/resources/effective-gno.md) prefers capturing the deployer in `init`; if you do, give tests another way in, such as a `SetOwner` only the current owner may call.) Never copy an address from an example: `g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5` is gnodev's test1 key, and anyone can sign with it.
14. **Tests**: `testing.SetRealm(testing.NewUserRealm(addr))` to act as a user, `testing.SetOriginSend(coins)`, `testing.SkipHeights(n)`, `uassert.AbortsContains(t, cur, "msg", fn)` from `gno.land/p/nt/uassert/v0`. Config is `gnomod.toml`, not `gno.mod`.

## One realm that uses all of it

Compiles and passes tests on v1.8.1 and v1.9.0:

```go
package tipjar

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

const owner = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5") // gnodev's test1 key, whose mnemonic is public: put YOUR address here

var (
	totals avl.Tree // address string -> int64
	opened = runtime.ChainHeight()
)

// Tip records the ugnot sent with this call.
func Tip(cur realm) {
	if !cur.Previous().IsUserCall() { // else a script could spend the coins first
		panic("call Tip directly")
	}
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= 0 {
		panic("send some ugnot")
	}
	who := cur.Previous().Address().String()
	prev, _ := totals.Get(who).(int64) // Get returns one value
	totals.Set(who, prev+amt)
	chain.Emit("Tipped", "from", who)
}

func TotalFrom(addr address) int64 {
	v, _ := totals.Get(addr.String()).(int64)
	return v
}

// Withdraw sends the realm's whole ugnot balance to the owner.
func Withdraw(cur realm) {
	if cur.Previous().Address() != owner {
		panic("only the owner")
	}
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	self := cur.Address()
	bal := b.GetCoin(self, "ugnot")
	b.SendCoins(self, owner, chain.Coins{{"ugnot", bal}})
}
```

## Sources

Each rule, in the gno source at tag v1.8.1, so you can check it instead of trusting this page:

1. [gnovm/stdlibs](https://github.com/gnolang/gno/tree/v1.8.1/gnovm/stdlibs): `chain` is there, `std` is not.
2. and 3. [`Previous() realm`](https://github.com/gnolang/gno/blob/v1.8.1/gnovm/pkg/gnolang/gotypecheck.go#L43), the built-in `realm` type.
4. [examples/gno.land/p/nt](https://github.com/gnolang/gno/tree/v1.8.1/examples/gno.land/p/nt/avl): each library has a `v0` folder.
5. [`func (tree *Tree) Get(key string) any`](https://github.com/gnolang/gno/blob/v1.8.1/examples/gno.land/p/nt/avl/v0/tree.gno#L58)
6. [`func OriginSend() chain.Coins`](https://github.com/gnolang/gno/blob/v1.8.1/gnovm/stdlibs/chain/runtime/unsafe/unsafe.gno#L64)
7. [`func NewBanker(bt BankerType, rlm realm) Banker`](https://github.com/gnolang/gno/blob/v1.8.1/gnovm/stdlibs/chain/banker/banker.gno#L117)
8. [`func ChainHeight() int64`](https://github.com/gnolang/gno/blob/v1.8.1/gnovm/stdlibs/chain/runtime/native.gno#L11)
9. [`func Emit(typ string, attrs ...string)`](https://github.com/gnolang/gno/blob/v1.8.1/gnovm/stdlibs/chain/emit_event.gno#L18)
14. [testing helpers](https://github.com/gnolang/gno/blob/v1.8.1/gnovm/tests/stdlibs/testing/context_testing.gno#L96) and [`AbortsContains`](https://github.com/gnolang/gno/blob/v1.8.1/examples/gno.land/p/nt/uassert/v0/uassert.gno#L126)

## Where to look next

- Old code to new code, line by line: [[interrealm-cheat-sheet]] and [[outdated-tutorials]]
- An error message you do not recognize: look it up with `gno_render` `gno.land/r/nym-zhenyan030/lorekeeper:_errors?q=<the error>`, or read [[common-errors]]
- Go habits that break: [[go-gotchas]]
- Storing data, rendering, testing: [[storing-data]], [[render-patterns]], [[testing-realms]]
- Tokens and NFTs: [[tokens]]. A new version of a deployed realm: [[upgrading-realms]]
- Reviewing a realm for security: the core team's checklist for AI agents, [gno-ai-contract-review.md](https://github.com/gnolang/gno/blob/master/docs/resources/gno-ai-contract-review.md), and [[realm-security]]
- How to use a specific realm: its docs page, `r.<namespace>.<name>` (see the home page list)
