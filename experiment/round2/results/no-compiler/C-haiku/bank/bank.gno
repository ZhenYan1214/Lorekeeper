package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

var balances avl.Tree // address string -> int64

// Deposit adds the ugnot sent with this call to the caller's balance.
func Deposit(cur realm) {
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= 0 {
		panic("send some ugnot")
	}
	who := cur.Previous().Address()
	prev, _ := balances.Get(who.String()).(int64)
	balances.Set(who.String(), prev+amt)
}

// Balance returns the balance of addr.
func Balance(addr address) int64 {
	v, _ := balances.Get(addr.String()).(int64)
	return v
}

// Withdraw subtracts amount from the caller's balance and sends it back.
func Withdraw(cur realm, amount int64) {
	if amount <= 0 {
		panic("amount must be positive")
	}
	who := cur.Previous().Address()
	bal := Balance(who)
	if amount > bal {
		panic("insufficient balance")
	}
	balances.Set(who.String(), bal-amount)
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), who, chain.Coins{{"ugnot", amount}})
}
