# Tokens: GRC20 and GRC721

How to make a fungible token (`gno.land/p/nt/grc20/v0`) or an NFT collection (`gno.land/p/nt/grc721/v0`) on gno v1.8.1. Both packages are live on mainnet and Onyx. Every realm on this page compiles and passes its test with `gno test`.

## The model: a token, a ledger, tellers

`NewToken(...)` returns two values:

- `*Token`: the public, read-only view (`BalanceOf`, `TotalSupply`, `OwnerOf`, ...). Exporting it is safe: other realms read it.
- `*PrivateLedger`: mint, burn and admin powers. **Never export it**, never return it.

Writes go through a **teller**, which decides whose account a call acts on:

| Teller | Acts for | Use it |
|---|---|---|
| `ledger.CallerTeller()` | whoever called your realm (`cur.Previous()`) | in the token's own realm, behind `Transfer`, `Approve`, `TransferFrom` wrappers. Anywhere else it fails with `caller teller is confined to the token's own realm` |
| `tok.RealmTeller(0, cur)` | the address of the realm that builds it | in another realm that holds tokens: an escrow, a DEX, a DAO treasury |
| `tok.ReadonlyTeller()` | nobody: writes panic | to hand out read access |
| `ledger.ImpersonateTeller(addr)` | `addr` | admin flows only: it moves anyone's tokens |

Teller methods take a leading `0` (an unused `int`) and your `cur`: `teller.Transfer(0, cur, to, amount)`. They return an `error`: panic on it, so the transaction reverts.

The `0` in `NewToken(..., 0, cur)` is a `seqid.ID`: use different ids to create several tokens in one realm.

## GRC20: a capped token

```go
package token

import (
	"chain"
	"strconv"

	"gno.land/p/nt/grc20/v0"
	"gno.land/r/nt/grc20reg/v0"
)

const owner = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5") // gnodev's test1 key: put YOUR address here

const maxSupply int64 = 1_000_000_000_000 // 1,000,000 tokens with 6 decimals

var (
	Token  *grc20.Token        // public: other realms read balances and build RealmTellers from it
	ledger *grc20.PrivateLedger // never export
	teller grc20.Teller
)

func init(cur realm) {
	Token, ledger = grc20.NewToken("Capped Token", "CAP", 6, 0, cur)
	teller = ledger.CallerTeller()
	grc20reg.Register(cross(cur), Token, "") // listed in the token registry, so wallets and apps find it
}

func Mint(cur realm, to address, amount int64) {
	if cur.Previous().Address() != owner {
		panic("only the owner mints")
	}
	if amount <= 0 || Token.TotalSupply()+amount > maxSupply {
		panic("amount must be positive and stay under the cap")
	}
	if err := ledger.Mint(to, amount); err != nil {
		panic(err.Error())
	}
	chain.Emit("Minted", "to", to.String(), "amount", strconv.FormatInt(amount, 10))
}

func Transfer(cur realm, to address, amount int64) {
	if err := teller.Transfer(0, cur, to, amount); err != nil {
		panic(err.Error())
	}
}

func Approve(cur realm, spender address, amount int64) {
	if err := teller.Approve(0, cur, spender, amount); err != nil {
		panic(err.Error())
	}
}

func TransferFrom(cur realm, from, to address, amount int64) {
	if err := teller.TransferFrom(0, cur, from, to, amount); err != nil {
		panic(err.Error())
	}
}

func BalanceOf(addr address) int64 { return Token.BalanceOf(addr) }

func Render(path string) string { return Token.RenderHome() }
```

`*Token` also has `GetName`, `GetSymbol`, `GetDecimals`, `Allowance(owner, spender)`, `KnownAccounts` and `ID`. `*PrivateLedger` has `Mint`, `Burn`, `Transfer`, `Approve`, `TransferFrom` and `SpendAllowance`, all without permission checks: check the caller yourself before you call them.

## Another realm that moves users' tokens

The user approves the escrow realm's address on the token, then the escrow pulls the tokens with its own `RealmTeller`. It never holds a `CallerTeller`:

```go
package escrow

import (
	"gno.land/p/nt/avl/v0"
	"gno.land/r/you123/token"
)

var held avl.Tree // address string -> int64

// Deposit takes amount of the caller's tokens. First, the caller approves
// this realm: token.Approve(<escrow address>, amount).
func Deposit(cur realm, amount int64) {
	user := cur.Previous().Address()
	t := token.Token.RealmTeller(0, cur) // acts as this realm, the approved spender
	if err := t.TransferFrom(0, cur, user, cur.Address(), amount); err != nil {
		panic(err.Error())
	}
	v, _ := held.Get(user.String()).(int64)
	held.Set(user.String(), v+amount)
}

func Withdraw(cur realm, amount int64) {
	user := cur.Previous().Address()
	v, _ := held.Get(user.String()).(int64)
	if amount <= 0 || amount > v {
		panic("not that much held")
	}
	held.Set(user.String(), v-amount)
	if err := token.Token.RealmTeller(0, cur).Transfer(0, cur, user, amount); err != nil {
		panic(err.Error())
	}
}
```

The escrow's address is `chain.PackageAddress("gno.land/r/you123/escrow")`. Users approve it with `gnokey maketx call -pkgpath gno.land/r/you123/token -func Approve -args <escrow address> -args 300 ...`.

```go
package escrow_test

import (
	"chain"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/you123/escrow"
	"gno.land/r/you123/token"
)

func TestEscrow(cur realm, t *testing.T) {
	owner := address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5")
	alice := testutils.TestAddress("alice")
	escrowAddr := chain.PackageAddress("gno.land/r/you123/escrow")

	testing.SetRealm(testing.NewUserRealm(owner))
	token.Mint(cross(cur), alice, 1000)

	testing.SetRealm(testing.NewUserRealm(alice))
	uassert.AbortsContains(t, cur, "insufficient allowance", func() { escrow.Deposit(cross(cur), 300) })
	token.Approve(cross(cur), escrowAddr, 300)
	escrow.Deposit(cross(cur), 300)
	uassert.Equal(t, int64(700), token.BalanceOf(alice))
	uassert.Equal(t, int64(300), token.BalanceOf(escrowAddr))

	escrow.Withdraw(cross(cur), 100)
	uassert.Equal(t, int64(800), token.BalanceOf(alice))
}
```

## GRC721: an NFT collection with a mint fee

There is no `NewBasicNFT` or `grc721.Mint` in v1.8.1: AI models often write those from older code. Make the collection in `init`, mint through the ledger, and transfer through a `CallerTeller`. A `TokenID` is a string.

```go
package cards

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"
	"strconv"

	"gno.land/p/nt/grc721/v0"
)

const (
	owner   = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5") // gnodev's test1 key: put YOUR address here
	mintFee = int64(1_000_000)                                    // 1 GNOT
	maxMint = 1000
)

var (
	collection *grc721.Token
	ledger     *grc721.PrivateLedger // never export
	teller     grc721.Teller
	minted     int
)

func init(cur realm) {
	collection, ledger = grc721.NewToken("Gnome Cards", "GCARD", 0, cur)
	teller = ledger.CallerTeller()
}

// Mint mints the next card to the caller, for exactly mintFee ugnot sent with the call.
func Mint(cur realm) string {
	if !cur.Previous().IsUserCall() { // else a script could spend the fee first
		panic("call Mint directly")
	}
	if unsafe.OriginSend().AmountOf("ugnot") != mintFee {
		panic("send exactly 1000000ugnot")
	}
	if minted >= maxMint {
		panic("sold out")
	}
	minted++
	tid := grc721.TokenID(strconv.Itoa(minted))
	to := cur.Previous().Address()
	if err := ledger.Mint(to, tid); err != nil {
		panic(err.Error())
	}
	chain.Emit("Minted", "to", to.String(), "tid", string(tid))
	return string(tid)
}

func TransferFrom(cur realm, from, to address, tid string) {
	if err := teller.TransferFrom(0, cur, from, to, grc721.TokenID(tid)); err != nil {
		panic(err.Error())
	}
}

func Approve(cur realm, to address, tid string) {
	if err := teller.Approve(0, cur, to, grc721.TokenID(tid)); err != nil {
		panic(err.Error())
	}
}

// Withdraw sends the collected fees to the owner.
func Withdraw(cur realm) {
	if cur.Previous().Address() != owner {
		panic("only the owner")
	}
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	bal := b.GetCoin(cur.Address(), "ugnot")
	b.SendCoins(cur.Address(), owner, chain.Coins{{"ugnot", bal}})
}

func OwnerOf(tid string) address {
	a, err := collection.OwnerOf(grc721.TokenID(tid))
	if err != nil {
		panic(err.Error())
	}
	return a
}

func Render(path string) string {
	return `# Gnome Cards

` + strconv.Itoa(minted) + " of " + strconv.Itoa(maxMint) + " minted."
}
```

`*grc721.Token` reads: `OwnerOf(tid) (address, error)`, `BalanceOf(addr) (int64, error)`, `GetApproved(tid)`, `IsApprovedForAll(owner, operator)`, `TotalSupply()`. The ledger writes: `Mint(to, tid)`, `Burn(tid)`. The teller also has `SetApprovalForAll(0, cur, operator, approved)`. Metadata, royalties and enumeration are separate packages: `gno.land/p/nt/grc721/metadata/v0`, `.../royalty/v0`, `.../enumerable/v0`.

## Pitfalls

- **The owner in tests.** `owner := cur.Previous().Address()` inside `init` is the deployer on chain, but the empty address under `gno test`, so no test can act as the owner. Write the owner as a constant, as above. See [[testing-realms]].
- **A realm that holds tokens** uses `RealmTeller`, never a `CallerTeller` it got from somewhere: see the table above.
- **Fees from `Mint` land in the realm's account.** Only the realm can send them out, with a banker: [[coins-and-banker]].

See also: [[solidity-to-gno]] · [[useful-packages]] · [[realm-security]]
