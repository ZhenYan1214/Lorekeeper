# Interrealm v2 cheat sheet

Gno's API changed. The old `std` package is gone, and realm functions now take a `cur realm` parameter. Most tutorials, and most AI-generated Gno code, still use the old style and fail to compile. This page maps old code to new code.

Checked against **gno v1.8.1**, the version on mainnet; the examples also pass on **v1.9.0** (`onyx-1` runs v1.9.0-rc.2). Found something outdated? Click **Edit**: that is what this wiki is for.

## Imports

Old code imports one package, `std`. Now its pieces live in four:

| Package | What is in it |
|---|---|
| `chain` | `Emit`, `Coins`, `NewCoin`, `NewCoins`, `PackageAddress`, `CoinDenom` |
| `chain/runtime` | `ChainHeight`, `ChainID`, `ChainDomain`, `AssertOriginCall`, the `Realm` struct |
| `chain/runtime/unsafe` | `OriginCaller`, `OriginSend`, `CurrentRealm`, `PreviousRealm` |
| `chain/banker` | `NewBanker`, `NewReadonlyBanker`, `BankerType...` constants |

`address` and `realm` are now built-in types: no import needed.

## Old → new

| Old | New |
|---|---|
| `std.Address` | `address` (built-in) |
| `std.GetOrigCaller()`, `std.OriginCaller()` | `unsafe.OriginCaller()` |
| `std.PrevRealm()`, `std.PreviousRealm()` | `cur.Previous()` in a crossing function, or `unsafe.PreviousRealm()` |
| `std.CurrentRealm()` | `cur`, or `unsafe.CurrentRealm()` |
| `std.GetHeight()`, `std.ChainHeight()` | `runtime.ChainHeight()` |
| `std.GetChainID()`, `std.ChainID()` | `runtime.ChainID()` |
| `std.ChainDomain()` | `runtime.ChainDomain()` |
| `std.GetOrigSend()`, `std.OriginSend()` | `unsafe.OriginSend()` |
| `std.AssertOriginCall()` | `runtime.AssertOriginCall()` |
| `std.Emit(...)` | `chain.Emit(...)` |
| `std.Coins`, `std.NewCoin(...)` | `chain.Coins`, `chain.NewCoin(...)` |
| `std.DerivePkgAddr(path)` | `chain.PackageAddress(path)` |
| `std.NewBanker(std.BankerTypeRealmSend)` | `banker.NewBanker(banker.BankerTypeRealmSend, cur)` |
| `crossing()` as the first statement | `cur realm` as the first parameter |
| `cross(fn)(args)` | `fn(cross(cur), args)` |

## Crossing functions

A function that users call in a transaction must be a **crossing function**: its first parameter is `cur realm`.

```go
package counter

import "chain"

var count int

// Users can call this with gnokey, a wallet, or a gnoweb form.
func Increment(cur realm, by int) int {
	if by < 0 {
		panic("negative step")
	}
	caller := cur.Previous().Address() // who called this function
	count += by
	chain.Emit("Incremented", "by", caller.String())
	return count
}

// Read-only helpers need no cur: other realms can call them directly.
func Count() int { return count }
```

How to call one:

| From | Write |
|---|---|
| Another crossing function (same or other realm) | `counter.Increment(cross(cur), 1)` |
| `func main(cur realm)` of a `gnokey maketx run` script | `counter.Increment(cross(cur), 1)` |
| Same realm, without switching realm context | `Increment(cur, 1)` |

**Rules that trip people up:**

- `cur realm` must be the first parameter, and only in realm (`/r/`) code. Packages under `/p/` cannot have crossing functions or import realms.
- Users can only `MsgCall` crossing functions. An exported function without `cur realm` can still be called from another realm or from a `run` script.
- Never store a realm value: not `cur`, and not `cur.Previous()`. The transaction fails with `cannot persist realm value`. Store `cur.Previous().Address()` instead.

## Who called me?

| You want | Use |
|---|---|
| The direct caller: a user, or the realm that called you | `cur.Previous().Address()` |
| The account that signed the transaction | `unsafe.OriginCaller()` |
| Your own realm's address and path | `cur.Address()`, `cur.PkgPath()` |
| The deployer, inside `init()` | `unsafe.OriginCaller()` or `unsafe.PreviousRealm().Address()`: both name the deploying account, and only while `init()` runs. Under `gno test` they are the empty address, so write an owner as a constant |

Use `cur.Previous()` for permission checks. With `OriginCaller()`, any realm the user calls could call you in their name.

## The realm type and callbacks

A `realm` value has these methods: `Address()`, `PkgPath()`, `Previous()`, `IsUser()` (true for a user call and for a `maketx run` script), `IsUserCall()` (a direct MsgCall only), `IsUserRun()`, `IsCode()`, `IsEphemeral()`, `IsCurrent()`, `Sub(subpath)`, `Subpath()`, `String()`. A check like "only realms may call me" is `if cur.Previous().IsUser() { panic(...) }`.

Another realm's state is read-only to you. `other.X = 5` does not compile (`cannot directly mutate gno.land/r/you123/other.X from ...`), and writing through a pointer it exported, `other.Config.N = 7`, panics with `cannot directly modify readonly tainted object (use a method or crossing function)`. Call one of its crossing functions instead. Unlike Go, a copy does not help: `p := other.Page(1)[0]; p.Body = "x"` panics the same way, even when `Page` returned values. Build a value of your own type from its fields if you need to change it. The reverse matters for your own realm: a method called on a pointer you exported, such as `Set` on an `*avl.Tree`, runs with your realm's authority and its write is stored. Never export pointers to your state ([[realm-security]] item 8).

To let another realm run your code later, for example a DAO executing a proposal, hand it a callback. A closure keeps writing your realm's variables when the other realm calls it, even from a later transaction. Prefer a crossing callback, `func(cur realm)`, run with `cb(cross(cur))`, as `gno.land/r/gov/dao` does (`NewSimpleExecutor`): the callback then gets its own `cur`.

## Package paths moved

Library packages now live under `gno.land/p/nt/` with a version suffix:

| Old | New |
|---|---|
| `gno.land/p/demo/avl` | `gno.land/p/nt/avl/v0` |
| `gno.land/p/demo/ufmt` | `gno.land/p/nt/ufmt/v0` |
| `gno.land/p/demo/uassert` | `gno.land/p/nt/uassert/v0` |
| `gno.land/p/demo/testutils` | `gno.land/p/nt/testutils/v0` |
| `gno.land/p/demo/ownable` | `gno.land/p/nt/ownable/v0` |

Also in `p/nt/...`: `urequire`, `seqid`, `mux`, `grc20`, `grc721`, `mdalert` (tokens: [[tokens]]). `p/nt/addrset` is not deployed; use `gno.land/p/moul/addrset/v0`.

`avl.Tree.Get(key)` returns **one** value (`nil` if the key is missing). Use `Has(key)` to test for a key.

## Tests

```go
package counter_test

import (
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/you123/counter"
)

func TestIncrement(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	testing.SetRealm(testing.NewUserRealm(alice)) // the next call comes from alice
	uassert.Equal(t, 2, counter.Increment(cross(cur), 2))

	uassert.AbortsContains(t, cur, "negative", func() {
		counter.Increment(cross(cur), -1)
	})
}
```

- Put `testing.SetRealm(...)` **directly in the test function**. Inside a helper it changes the helper's frame, and your next call comes from the wrong realm.
- Use `uassert.AbortsContains` (not `PanicsContains`) when the panic happens across a realm boundary.
- `testing.SkipHeights(n)` moves the block height forward.
- Run from a folder that holds several packages, `gno test ./...` needs a `gnowork.toml` file (it can be empty) in that folder. Inside one package folder, its `gnomod.toml` is enough.

## Ask your AI to read this

This page is plain Markdown at [interrealm-cheat-sheet/raw](/r/nym-zhenyan030/lorekeeper:interrealm-cheat-sheet/raw). Every page of this wiki is listed for AI agents at [_llms](/r/nym-zhenyan030/lorekeeper:_llms). Paste either link into your assistant before it writes Gno.

See also: [[common-errors]] · [[onyx-onboarding]] · [[gnoweb-tags]]
