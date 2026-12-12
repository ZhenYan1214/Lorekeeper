package token

import (
	"chain"
	"strconv"

	"gno.land/p/nt/grc20/v0"
	"gno.land/p/nt/ownable/v0"
)

const ownerAddr = address("g1wymu47drhr0kuq2098m792lytgtj2nyx77yrsm") // put YOUR address here

const maxSupply int64 = 1_000_000_000_000 // 1M tokens with 6 decimals

var (
	token  *grc20.Token
	ledger *grc20.PrivateLedger
	teller grc20.Teller
	owner  *ownable.Ownable
)

func init(cur realm) {
	token, ledger = grc20.NewToken("Capped Token", "CAP", 6, 0, cur)
	teller = ledger.CallerTeller()
	owner = ownable.NewWithAddress(ownerAddr)
}

// views
func Owner() address                       { return owner.Owner() }
func TotalSupply() int64                   { return token.TotalSupply() }
func MaxSupply() int64                     { return maxSupply }
func BalanceOf(addr address) int64         { return token.BalanceOf(addr) }
func Allowance(own, spender address) int64 { return token.Allowance(own, spender) }

func Mint(cur realm, to address, amount int64) {
	owner.AssertOwnedBy(cur.Previous().Address())
	if amount <= 0 {
		panic("amount must be positive")
	}
	if token.TotalSupply()+amount > maxSupply {
		panic("cap exceeded")
	}
	if err := ledger.Mint(to, amount); err != nil {
		panic(err.Error())
	}
	chain.Emit("CappedMint", "to", to.String(), "amount", strconv.FormatInt(amount, 10))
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

func Render(path string) string { return token.RenderHome() }
