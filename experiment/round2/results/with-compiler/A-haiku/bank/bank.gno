package bank

import (
	"std"
)

var balances = map[std.Address]int64{}

// Deposit adds the ugnot sent with the call to the caller's balance.
func Deposit(cur realm) {
	amt := std.GetOrigSend().AmountOf("ugnot")
	if amt <= 0 {
		panic("no ugnot sent")
	}
	caller := std.GetOrigCaller()
	balances[caller] += amt
}

// Balance returns the balance of addr.
func Balance(addr std.Address) int64 {
	return balances[addr]
}

// Withdraw sends amount ugnot from the realm to the caller.
func Withdraw(cur realm, amount int64) {
	if amount <= 0 {
		panic("amount must be positive")
	}
	caller := std.GetOrigCaller()
	bal := balances[caller]
	if amount > bal {
		panic("insufficient balance")
	}
	balances[caller] = bal - amount
	banker := std.NewBanker(std.BankerTypeRealmSend)
	banker.SendCoins(std.CurrentRealm().Addr(), caller, std.Coins{std.Coin{Denom: "ugnot", Amount: amount}})
}
