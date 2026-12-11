package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime"
)

var balances = map[address]int64{}

func sentUgnot() int64 {
	var total int64
	for _, c := range runtime.OriginSend() {
		if c.Denom == "ugnot" {
			total += c.Amount
		}
	}
	return total
}

// Deposit credits the ugnot sent with the call to the caller.
func Deposit() {
	amt := sentUgnot()
	if amt <= 0 {
		panic("no ugnot sent")
	}
	caller := runtime.OriginCaller()
	balances[caller] += amt
}

// Balance returns the balance of addr.
func Balance(addr address) int64 {
	return balances[addr]
}

// Withdraw sends amount ugnot from the realm to the caller.
func Withdraw(amount int64) {
	if amount <= 0 {
		panic("amount must be positive")
	}
	caller := runtime.OriginCaller()
	if amount > balances[caller] {
		panic("insufficient balance")
	}
	balances[caller] -= amount
	pkg := runtime.CurrentRealm().Address()
	banker.NewBanker(banker.BankerTypeRealmSend).SendCoins(pkg, caller, chain.Coins{chain.Coin{Denom: "ugnot", Amount: amount}})
}
