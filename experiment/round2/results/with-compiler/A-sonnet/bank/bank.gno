package bank

import (
	"chain"
	"chain/banker"

	"gno.land/p/nt/avl/v0"
)

var (
	balances avl.Tree
	total    int64
) // address string -> int64

func Deposit(cur realm) {
	rb := banker.NewBanker(banker.BankerTypeReadonly, cur)
	amt := rb.GetCoins(cur.Address()).AmountOf("ugnot") - total
	if amt <= 0 {
		panic("no ugnot sent")
	}
	caller := cur.Previous().Address()
	total += amt
	balances.Set(caller.String(), Balance(caller)+amt)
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
	bal := Balance(caller)
	if amount <= 0 || amount > bal {
		panic("invalid amount")
	}
	total -= amount
	balances.Set(caller.String(), bal-amount)
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.NewCoins(chain.NewCoin("ugnot", amount)))
}
