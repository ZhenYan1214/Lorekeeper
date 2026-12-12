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
	caller := cur.Previous().Address().String()
	balances.Set(caller, Balance(cur.Previous().Address())+amount)
}

// Balance returns the balance of addr.
func Balance(addr address) int64 {
	v := balances.Get(addr.String())
	if v == nil {
		return 0
	}
	return v.(int64)
}

// Withdraw sends amount ugnot from the realm to the caller.
func Withdraw(cur realm, amount int64) {
	caller := cur.Previous().Address()
	if amount <= 0 {
		panic("amount must be positive")
	}
	bal := Balance(caller)
	if amount > bal {
		panic("insufficient balance")
	}
	balances.Set(caller.String(), bal-amount)
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.NewCoins(chain.NewCoin("ugnot", amount)))
}
