package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

// balances maps an address (as string) to its ugnot balance (int64).
// An AVL tree is used instead of a map so that persisted keyed state
// loads lazily and is never rewritten wholesale.
var balances avl.Tree

// Deposit credits the ugnot sent with this call to the caller's balance.
// Only a direct user call (MsgCall from an EOA) is accepted, so the coins
// in OriginSend are known to come from the caller. Panics if no ugnot
// was sent.
func Deposit(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("deposit must be a direct user call")
	}
	amount := unsafe.OriginSend().AmountOf("ugnot")
	if amount <= 0 {
		panic("no ugnot sent")
	}
	caller := cur.Previous().Address()
	setBalance(caller, balanceOf(caller)+amount)
}

// Balance returns the ugnot balance of addr, or 0 if it has none.
func Balance(addr address) int64 {
	return balanceOf(addr)
}

// Withdraw subtracts amount ugnot from the caller's balance and sends
// that many ugnot from the realm to the caller. Panics if amount is not
// positive or is more than the caller's balance.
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
	b.SendCoins(cur.Address(), caller, chain.Coins{{Denom: "ugnot", Amount: amount}})
}

func balanceOf(addr address) int64 {
	key := addr.String()
	if !balances.Has(key) {
		return 0
	}
	return balances.Get(key).(int64)
}

func setBalance(addr address, amount int64) {
	balances.Set(addr.String(), amount)
}
