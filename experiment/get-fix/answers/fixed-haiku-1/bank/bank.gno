package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

// balances maps an owner address (as string) to its ugnot balance (int64).
// An AVL tree is used instead of a map because it is persisted state.
var balances avl.Tree

func balanceOf(key string) int64 {
	v := balances.Get(key)
	if v == nil {
		return 0
	}
	return v.(int64)
}

// Deposit credits the ugnot sent with this call to the caller's balance.
// It must be a direct user call (MsgCall from an EOA) and must send ugnot.
func Deposit(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("deposit must be a direct user call")
	}
	amount := unsafe.OriginSend().AmountOf("ugnot")
	if amount <= 0 {
		panic("no ugnot sent")
	}
	key := cur.Previous().Address().String()
	balances.Set(key, balanceOf(key)+amount)
}

// Balance returns the deposited ugnot balance of addr.
func Balance(addr address) int64 {
	return balanceOf(addr.String())
}

// Withdraw sends amount ugnot from the realm to the caller and debits the
// caller's balance.
func Withdraw(cur realm, amount int64) {
	if amount <= 0 {
		panic("amount must be positive")
	}
	caller := cur.Previous().Address()
	key := caller.String()
	bal := balanceOf(key)
	if amount > bal {
		panic("amount exceeds balance")
	}
	balances.Set(key, bal-amount)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{chain.Coin{Denom: "ugnot", Amount: amount}})
}
