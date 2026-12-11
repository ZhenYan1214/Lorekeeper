package tipjar

import (
	"chain"
	"chain/banker"
	"chain/runtime"

	"gno.land/p/nt/avl"
)

const owner address = "g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5"

var tips avl.Tree // address string -> int64

// Tip records the ugnot sent along with the call.
func Tip(cur realm) {
	sent := banker.OriginSend()
	amount := sent.AmountOf("ugnot")
	if amount <= 0 {
		panic("no ugnot sent")
	}
	sender := runtime.OriginCaller()
	key := sender.String()
	var total int64
	if v, ok := tips.Get(key); ok {
		total = v.(int64)
	}
	tips.Set(key, total+amount)
}

// TotalFrom returns the total ugnot tipped by addr.
func TotalFrom(addr address) int64 {
	v, ok := tips.Get(addr.String())
	if !ok {
		return 0
	}
	return v.(int64)
}

// Withdraw sends the realm's entire ugnot balance to the owner.
func Withdraw(cur realm) {
	if runtime.PreviousRealm().Address() != owner {
		panic("only the owner can withdraw")
	}
	b := banker.NewBanker(banker.BankerTypeRealmSend)
	self := runtime.CurrentRealm().Address()
	bal := b.GetCoins(self).AmountOf("ugnot")
	if bal <= 0 {
		return
	}
	b.SendCoins(self, owner, chain.NewCoins(chain.NewCoin("ugnot", bal)))
}
