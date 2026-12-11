package tipjar

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

const owner = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5")

var tips avl.Tree // address string -> int64

// Tip records the ugnot sent with the call, per sender.
func Tip(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("direct user call only")
	}
	amount := unsafe.OriginSend().AmountOf("ugnot")
	if amount <= 0 {
		panic("no ugnot sent")
	}
	k := cur.Previous().Address().String()
	total := int64(0)
	if v, ok := tips.Get(k); ok {
		total = v.(int64)
	}
	tips.Set(k, total+amount)
}

// TotalFrom returns the total ugnot tipped by addr.
func TotalFrom(addr address) int64 {
	if v, ok := tips.Get(addr.String()); ok {
		return v.(int64)
	}
	return 0
}

// Withdraw sends the realm's entire ugnot balance to the owner. Owner only.
func Withdraw(cur realm) {
	if cur.Previous().Address() != owner {
		panic("owner only")
	}
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	self := cur.Address()
	bal := b.GetCoins(self).AmountOf("ugnot")
	if bal > 0 {
		b.SendCoins(self, owner, chain.Coins{{Denom: "ugnot", Amount: bal}})
	}
}
