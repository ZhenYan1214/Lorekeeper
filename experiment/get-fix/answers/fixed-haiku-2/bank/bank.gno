package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

const denom = "ugnot"

// balances maps an address (as string) to its ugnot balance (int64).
// Zero balances are removed so that storage is released.
var balances avl.Tree

func balanceOf(addr address) int64 {
	if v, ok := balances.Get(addr.String()).(int64); ok {
		return v
	}
	return 0
}

func setBalance(addr address, amount int64) {
	key := addr.String()
	if amount == 0 {
		balances.Remove(key)
		return
	}
	balances.Set(key, amount)
}

// Deposit credits the ugnot sent with this transaction to the caller.
// Only a direct user call (MsgCall from an EOA) may deposit, so an
// intermediate realm or a MsgRun script cannot take credit for coins
// that a user sent.
func Deposit(cur realm) {
	caller := cur.Previous()
	if !caller.IsUserCall() {
		panic("Deposit must be a direct user call")
	}
	amount := unsafe.OriginSend().AmountOf(denom)
	if amount <= 0 {
		panic("no ugnot sent")
	}
	setBalance(caller.Address(), balanceOf(caller.Address())+amount)
}

// Balance returns the ugnot balance held for addr in this realm.
func Balance(addr address) int64 {
	return balanceOf(addr)
}

// Withdraw sends amount ugnot from the realm to the caller.
// The balance is reduced before the coins are sent.
func Withdraw(cur realm, amount int64) {
	if amount <= 0 {
		panic("amount must be positive")
	}
	caller := cur.Previous().Address()
	bal := balanceOf(caller)
	if amount > bal {
		panic("insufficient balance")
	}
	setBalance(caller, bal-amount)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{{Denom: denom, Amount: amount}})
}
