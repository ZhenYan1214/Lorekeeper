package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

var balances avl.Tree // address string -> int64

// Deposit credits the ugnot sent with the call to the caller's balance.
func Deposit(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("direct user call only")
	}
	amount := unsafe.OriginSend().AmountOf("ugnot")
	if amount <= 0 {
		panic("no ugnot sent")
	}
	caller := cur.Previous().Address()
	balances.Set(caller.String(), Balance(caller)+amount)
}

// Balance returns the deposited balance of addr in ugnot.
func Balance(addr address) int64 {
	v, ok := balances.Get(addr.String()).(int64)
	if !ok {
		return 0
	}
	return v
}

// Withdraw sends amount ugnot from the realm to the caller, debiting their balance.
func Withdraw(cur realm, amount int64) {
	if amount <= 0 {
		panic("amount must be positive")
	}
	caller := cur.Previous().Address()
	bal := Balance(caller)
	if amount > bal {
		panic("insufficient balance")
	}
	balances.Set(caller.String(), bal-amount)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{{Denom: "ugnot", Amount: amount}})
}
