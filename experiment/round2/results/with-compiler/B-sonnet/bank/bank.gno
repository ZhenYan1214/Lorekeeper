package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

var balances avl.Tree // address string -> int64

func Deposit(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("direct user call only")
	}
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= 0 {
		panic("no ugnot sent")
	}
	key := cur.Previous().Address().String()
	balances.Set(key, Balance(cur.Previous().Address())+amt)
}

func Balance(addr address) int64 {
	v := balances.Get(addr.String())
	if v == nil {
		return 0
	}
	return v.(int64)
}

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
