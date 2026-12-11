package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

var balances avl.Tree // address string -> int64

func Deposit(cur realm) {
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= 0 {
		panic("send some ugnot")
	}
	who := cur.Previous().Address().String()
	prev, _ := balances.Get(who).(int64)
	balances.Set(who, prev+amt)
}

func Balance(addr address) int64 {
	v, _ := balances.Get(addr.String()).(int64)
	return v
}

func Withdraw(cur realm, amount int64) {
	who := cur.Previous().Address()
	bal, _ := balances.Get(who.String()).(int64)
	if amount <= 0 || amount > bal {
		panic("invalid amount")
	}
	balances.Set(who.String(), bal-amount)
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), who, chain.Coins{{"ugnot", amount}})
}
