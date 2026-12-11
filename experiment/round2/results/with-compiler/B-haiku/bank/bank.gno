package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

// balances maps an address string to its ugnot balance (int64).
var balances avl.Tree

// Deposit credits the ugnot sent with this call to the caller's balance.
// EOA-only, so an intermediate realm cannot consume the payment.
func Deposit(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("only a direct user call can deposit")
	}
	amount := unsafe.OriginSend().AmountOf("ugnot")
	if amount <= 0 {
		panic("no ugnot sent")
	}
	caller := cur.Previous().Address()
	balances.Set(caller.String(), Balance(caller)+amount)
}

// Balance returns the ugnot balance of addr.
func Balance(addr address) int64 {
	if !balances.Has(addr.String()) {
		return 0
	}
	return balances.Get(addr.String()).(int64)
}

// Withdraw sends amount ugnot from the realm to the caller.
func Withdraw(cur realm, amount int64) {
	if amount <= 0 {
		panic("amount must be positive")
	}
	caller := cur.Previous().Address()
	bal := Balance(caller)
	if amount > bal {
		panic("amount exceeds balance")
	}
	balances.Set(caller.String(), bal-amount)
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{{Denom: "ugnot", Amount: amount}})
}
