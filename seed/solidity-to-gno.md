# From Solidity to Gno

How Solidity concepts map to Gno, with a tested token example. Checked against gno v1.8.x (interrealm v2). For the full list of runtime functions see [[interrealm-cheat-sheet]].

## The map

| Solidity | Gno |
|---|---|
| `contract` | a realm: a package at `gno.land/r/<namespace>/<name>` |
| `library` | a pure package at `gno.land/p/<namespace>/<name>` (no state) |
| storage variables | package-level variables, saved after each transaction |
| `mapping(address => uint)` | `avl.Tree` from `gno.land/p/nt/avl/v0`, keyed by `addr.String()` |
| `constructor` | `func init(cur realm)`: runs once, when the package goes live |
| `function f() external` | `func F(cur realm, ...)`: a crossing function users can call |
| `view` / `pure` | a function without `cur realm`, queried for free with `vm/qeval`; plus `Render(path string) string` for the web page |
| `msg.sender` | `cur.Previous().Address()` |
| `tx.origin` | `unsafe.OriginCaller()` (package `chain/runtime/unsafe`); not for auth, see below |
| `msg.value`, `payable` | `unsafe.OriginSend()`, guarded by `runtime.AssertOriginCall()` |
| `address(this)` | `cur.Address()` |
| `address(this).balance` | `banker.NewReadonlyBanker().GetCoin(cur.Address(), "ugnot")` |
| `payable(to).transfer(x)` | `banker.NewBanker(banker.BankerTypeRealmSend, cur).SendCoins(cur.Address(), to, coins)` |
| `emit Event(a, b)` | `chain.Emit("Event", "key1", "value1", "key2", "value2")`: string pairs only |
| `modifier onlyOwner` | `gno.land/p/nt/ownable/v0`: `owner.AssertOwnedBy(cur.Previous().Address())` |
| `require(c, "msg")`, `revert` | `if !c { panic("msg") }` |
| `block.number`, `block.timestamp` | `runtime.ChainHeight()`, `time.Now()` (block time) |
| `OtherContract(addr).f()` | import its path, call `other.F(cross(cur), ...)` |
| ERC20 / ERC721 | `gno.land/p/nt/grc20/v0` / `gno.land/p/nt/grc721/v0` |
| `uint256` | no native 256-bit type: use `gno.land/p/onbloc/uint256/v0` (live on mainnet); grc20 amounts are `int64` |
| `keccak256(...)` | `crypto/keccak256`: `keccak256.Sum256(data)`. No `math/big` |
| proxy / upgrade | none: code is immutable; deploy `.../v2` and migrate |

## Example: an ownable, payable token

Tested with `gno test` on gno v1.8.x.

```go
package mytoken

import (
	"chain"
	"chain/runtime"
	"chain/runtime/unsafe"
	"strconv"

	"gno.land/p/nt/grc20/v0"
	"gno.land/p/nt/ownable/v0"
)

// Storage variables are package globals.
var (
	token  *grc20.Token
	ledger *grc20.PrivateLedger // mint/burn rights: never export it
	teller grc20.Teller         // acts for whoever calls this realm
	owner  *ownable.Ownable
)

// The owner as a constant: cur.Previous() in init would be the empty address under gno test.
const admin = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5") // gnodev's test1 key: put YOUR address here

// constructor: runs once, when the package goes live.
func init(cur realm) {
	token, ledger = grc20.NewToken("Demo Token", "DEMO", 6, 0, cur)
	teller = ledger.CallerTeller()
	owner = ownable.NewWithAddress(admin)
}

// view: no cur parameter, free to query.
func BalanceOf(addr address) int64 { return token.BalanceOf(addr) }

func Transfer(cur realm, to address, amount int64) {
	if err := teller.Transfer(0, cur, to, amount); err != nil {
		panic(err.Error()) // revert: the whole transaction rolls back
	}
}

// onlyOwner
func Mint(cur realm, to address, amount int64) {
	owner.AssertOwnedBy(cur.Previous().Address())
	if err := ledger.Mint(to, amount); err != nil {
		panic(err.Error())
	}
}

// payable: 1 ugnot buys 1 unit of DEMO.
func Buy(cur realm) {
	runtime.AssertOriginCall() // only a user's direct MsgCall
	paid := unsafe.OriginSend().AmountOf("ugnot")
	if paid <= 0 {
		panic("attach ugnot with -send")
	}
	buyer := cur.Previous().Address()
	if err := ledger.Mint(buyer, paid); err != nil {
		panic(err.Error())
	}
	chain.Emit("Bought", "buyer", buyer.String(), "ugnot", strconv.FormatInt(paid, 10))
}

func Render(path string) string { return token.RenderHome() }
```

Buy with 1 GNOT attached:

```bash
gnokey maketx call -pkgpath gno.land/r/you123/mytoken -func Buy \
  -send 1000000ugnot \
  -gas-fee 1000000ugnot -gas-wanted 50000000 \
  -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 mykey
```

grc20 already emits `Transfer` (a mint has an empty `from`, a burn an empty `to`) and `Approval` events, plus `NewToken` at creation. A capped supply, a registry entry and a second realm moving users' tokens: [[tokens]]. A non-owner calling `Mint` gets `ownable: caller is not owner`.

## A mapping

```go
package votes

import "gno.land/p/nt/avl/v0"

var votes avl.Tree // mapping(address => int)

func Vote(cur realm, n int) {
	votes.Set(cur.Previous().Address().String(), n)
}

func VoteOf(addr address) int {
	v := votes.Get(addr.String())
	if v == nil {
		return 0 // Solidity's default value
	}
	return v.(int)
}
```

Keys are strings and iterate in sorted order (`votes.Iterate("", "", cb)`). A plain Go `map` also works and is cheaper below a few hundred entries.

## Differences that bite

- **Returning an error does not revert.** State you changed before `return err` is saved. Only `panic` rolls back.
- **`tx.origin` is as unsafe as in Solidity.** Any realm the user calls can call you, and `unsafe.OriginCaller()` is still the user. Use `cur.Previous().Address()`.
- **`msg.value` is per transaction, not per call.** `unsafe.OriginSend()` returns the coins attached to the whole message, so every realm in the call chain sees them. Pair it with `runtime.AssertOriginCall()`, as `gno.land/r/gnoland/wugnot` does.
- **No upgrades.** A path can be deployed once (`package already exists`). Plan the migration before you deploy v1: [[upgrading-realms]].
- **Calls into other realms are explicit.** `other.F(cross(cur))` switches to the other realm's storage and identity. Inside it, `cur.Previous()` is your realm.
- **No `fallback` / `receive`.** Coins can also arrive by a plain bank send that runs no code.

See also: [[interrealm-cheat-sheet]] · [[go-gotchas]] · [[coins-and-banker]] · [[realm-security]]
