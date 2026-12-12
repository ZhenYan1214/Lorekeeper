package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

const denom = "ugnot"

// balances maps an address (as string) to its int64 ugnot balance.
var balances avl.Tree

// Deposit credits the caller with the ugnot sent along with this call.
// Only a direct user call (MsgCall from an EOA) is accepted, so the
// amount checked is the amount this realm actually received.
func Deposit(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("deposit: only direct user calls are accepted")
	}
	amount := unsafe.OriginSend().AmountOf(denom)
	if amount <= 0 {
		panic("deposit: no ugnot sent")
	}
	credit(cur.Previous().Address().String(), amount)
}

// Balance returns the ugnot balance held for addr.
func Balance(addr address) int64 {
	return get(addr.String())
}

// Withdraw sends amount ugnot from the realm to the caller.
func Withdraw(cur realm, amount int64) {
	caller := cur.Previous().Address()
	if amount <= 0 {
		panic("withdraw: amount must be positive")
	}
	if amount > get(caller.String()) {
		panic("withdraw: amount exceeds balance")
	}
	credit(caller.String(), -amount)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{chain.Coin{Denom: denom, Amount: amount}})
}

func get(key string) int64 {
	v, ok := balances.Get(key)
	if !ok {
		return 0
	}
	return v.(int64)
}

func credit(key string, delta int64) {
	balances.Set(key, get(key)+delta)
}
