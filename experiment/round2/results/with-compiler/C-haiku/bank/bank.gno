package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

// balances: address string -> int64 ugnot
var balances avl.Tree

// Deposit adds the ugnot sent with this call to the caller's balance.
func Deposit(cur realm) {
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= 0 {
		panic("send some ugnot")
	}
	who := cur.Previous().Address().String()
	prev, _ := balances.Get(who).(int64)
	balances.Set(who, prev+amt)
}

// Balance returns the balance of addr.
func Balance(addr address) int64 {
	v, _ := balances.Get(addr.String()).(int64)
	return v
}

// Withdraw subtracts amount from the caller's balance and sends it to the caller.
func Withdraw(cur realm, amount int64) {
	caller := cur.Previous().Address()
	if amount <= 0 {
		panic("amount must be positive")
	}
	key := caller.String()
	bal, _ := balances.Get(key).(int64)
	if amount > bal {
		panic("insufficient balance")
	}
	balances.Set(key, bal-amount)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{{"ugnot", amount}})
}
