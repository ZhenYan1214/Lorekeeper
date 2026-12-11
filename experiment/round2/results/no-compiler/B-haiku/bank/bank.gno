package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"
)

var balances = make(map[address]int64)

// Deposit credits the ugnot sent with this call to the caller.
func Deposit(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("deposit must be a direct user call")
	}
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= 0 {
		panic("no ugnot sent")
	}
	caller := cur.Previous().Address()
	balances[caller] += amt
}

// Balance returns the balance of addr in ugnot.
func Balance(addr address) int64 {
	return balances[addr]
}

// Withdraw sends amount ugnot from the realm to the caller.
func Withdraw(cur realm, amount int64) {
	caller := cur.Previous().Address()
	if amount <= 0 {
		panic("amount must be positive")
	}
	if amount > balances[caller] {
		panic("insufficient balance")
	}
	balances[caller] -= amount
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{{Denom: "ugnot", Amount: amount}})
}
