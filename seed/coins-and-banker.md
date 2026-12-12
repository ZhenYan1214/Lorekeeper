# Receiving and sending GNOT

How a realm takes coins from a caller, holds them, and pays them out with `chain/banker`. Checked against gno v1.8.1.

## TL;DR

- Users attach coins with `-send 1000000ugnot` on `gnokey maketx call`. The chain moves them to the realm's address **before** your function runs.
- Inside the function, `unsafe.OriginSend()` (package `chain/runtime/unsafe`) tells you what was attached. Read it, never an amount argument.
- To pay out, `banker.NewBanker(banker.BankerTypeRealmSend, cur)` then `SendCoins(cur.Address(), to, coins)`.
- 1 GNOT = 1,000,000 ugnot. All amounts on chain are in `ugnot`.

## Example: a tip jar

```go
package tipjar

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/ufmt/v0"
)

// Write the owner as a constant. Read from cur.Previous() in init, it would
// be the deployer on chain but the empty address under gno test.
const owner = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5") // gnodev's test1 key: put YOUR address here

var (
	total int64    // ugnot tipped, all time
	tips  avl.Tree // tipper address -> int64 ugnot
)

// Tip records the ugnot attached with -send.
func Tip(cur realm) {
	runtime.AssertOriginCall() // only a direct gnokey/wallet call
	amount := unsafe.OriginSend().AmountOf("ugnot")
	if amount <= 0 {
		panic("attach ugnot, e.g. -send 1000000ugnot")
	}
	from := cur.Previous().Address().String()
	prev, _ := tips.Get(from).(int64)
	tips.Set(from, prev+amount)
	total += amount
	chain.Emit("Tip", "from", from, "ugnot", ufmt.Sprintf("%d", amount))
}

// Withdraw sends the whole balance of the realm to the owner.
func Withdraw(cur realm) int64 {
	if cur.Previous().Address() != owner {
		panic("only the owner can withdraw")
	}
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	bal := b.GetCoin(cur.Address(), "ugnot")
	if bal == 0 {
		panic("nothing to withdraw")
	}
	b.SendCoins(cur.Address(), owner, chain.NewCoins(chain.NewCoin("ugnot", bal)))
	return bal
}

func TippedBy(addr address) int64 {
	v, _ := tips.Get(addr.String()).(int64)
	return v
}

func Render(_ string) string {
	return ufmt.Sprintf(`# Tip jar

%d ugnot tipped by %d people.`, total, tips.Size())
}
```

Its test: a 500 ugnot tip, a refused withdraw by a stranger, a withdraw by the owner. Set what was attached with `testing.SetOriginSend(...)` and credit the realm yourself with `testing.IssueCoins(...)`: the test runner does not move coins for you.

```go
package tipjar_test

import (
	"chain"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/you123/tipjar"
)

func TestTipJar(cur realm, t *testing.T) {
	owner := address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5")
	alice := testutils.TestAddress("alice")
	tip := chain.NewCoins(chain.NewCoin("ugnot", 500))

	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginSend(tip)
	testing.IssueCoins(chain.PackageAddress("gno.land/r/you123/tipjar"), tip)
	tipjar.Tip(cross(cur))
	uassert.Equal(t, int64(500), tipjar.TippedBy(alice))

	testing.SetOriginSend(nil)
	uassert.AbortsContains(t, cur, "only the owner", func() { tipjar.Withdraw(cross(cur)) })

	testing.SetRealm(testing.NewUserRealm(owner))
	uassert.Equal(t, int64(500), tipjar.Withdraw(cross(cur)))
}
```

Tip 1 GNOT, then withdraw:

```bash
gnokey maketx call -pkgpath gno.land/r/you123/tipjar -func Tip \
  -send 1000000ugnot -gas-fee 1000000ugnot -gas-wanted 10000000 \
  -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 mykey

gnokey maketx call -pkgpath gno.land/r/you123/tipjar -func Withdraw \
  -gas-fee 1000000ugnot -gas-wanted 10000000 \
  -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 mykey
```

## How receiving works

1. The signer's coins move to the realm's address, then the function runs.
2. If the function panics, the whole message is undone, coins included.
3. **If the realm never reads the attached coins, the call fails** with an "unobserved send" error ("never read the send-envelope"), so coins cannot get stuck in a realm that does not know it was paid. Calling `unsafe.OriginSend()`, or spending through an `OriginSend` banker, counts as reading.
4. `OriginSend()` reports what was attached to the **whole transaction**, not to your function. If another realm or a `maketx run` script calls you, the coins went to the caller, not you. `runtime.AssertOriginCall()` panics with `invalid non-origin call` unless your function is the one the message named, which closes that hole.

You cannot pay a realm in its deploy transaction on Onyx or mainnet: both use the `inert` policy, under which `init()` runs later, so `addpkg -send` is refused. Fund it after it is live, with a call like `Tip`.

## Banker types

| Type | Get it with | May |
|---|---|---|
| `BankerTypeReadonly` | `banker.NewReadonlyBanker()` | read balances only. Needs no realm, so `Render` can use it. |
| `BankerTypeOriginSend` | `banker.NewBanker(banker.BankerTypeOriginSend, cur)` | spend at most what this message attached to this realm. Valid only during that message; storing it aborts the transaction. |
| `BankerTypeRealmSend` | `banker.NewBanker(banker.BankerTypeRealmSend, cur)` | spend anything the realm holds. |
| `BankerTypeRealmIssue` | `banker.NewBanker(banker.BankerTypeRealmIssue, cur)` | also issue and remove the realm's own coin denominations. |

`NewBanker` takes the realm as its second argument and panics unless it is the live `cur`. A banker can only send **from** `cur.Address()`. Methods: `GetCoins`, `GetCoin`, `SendCoins`, `TotalCoin`, `IssueCoin`, `RemoveCoin`; they panic instead of returning errors. To check one balance use `GetCoin(addr, "ugnot")`: `GetCoins` reads every denom the address holds, and anyone can send it more, so its gas cost is not yours to bound. Source: [chain/banker/banker.gno](https://github.com/gnolang/gno/blob/master/gnovm/stdlibs/chain/banker/banker.gno).

Never pass your `cur` to code you do not trust: with it, that code can create a `RealmSend` banker for your address and keep it forever.

## Addresses and balances

- Inside the realm: `cur.Address()`. Anywhere: `chain.PackageAddress("gno.land/r/you123/tipjar")`.
- `chain.Coins` helpers: `AmountOf("ugnot")`, `IsZero()`, `Add`, `String()`.
- From the command line, `bank/balances` answers in ugnot:

```bash
gnokey query bank/balances/g1yourAddress -remote https://rpc.onyx.testnets.gno.land:443
```

## Common mistakes

- **Trusting an amount argument.** `Tip(cur, amount int64)` lets anyone claim any amount. Read `OriginSend()`.
- **Checking the coin count, not the denom.** Use `AmountOf("ugnot")`; a caller can attach other coins.
- **Paying out before recording.** Update your balances first, then send or call another realm; a panic after that undoes both.
- **Using `unsafe.OriginCaller()` for auth.** Use `cur.Previous().Address()`: a realm in between could act as the signer.
- **Mixing units.** Amounts are ugnot: `-send 1000000ugnot` is 1 GNOT, `-send 1ugnot` is a millionth of one.

See also: [[realm-security]] · [[interrealm-cheat-sheet]] · [[storing-data]] · [[gnokey-commands]]
