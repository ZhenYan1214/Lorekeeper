package tipjar

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

var owner = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5")

var tips avl.Tree // sender address string -> int64 ugnot, summed

// Tip records the ugnot attached to this call, summed per sender.
func Tip(cur realm) {
	// Only a direct user call, so a realm in between cannot
	// claim coins attached to the whole transaction.
	if !cur.Previous().IsUserCall() {
		panic("tip must come from a user call")
	}
	amount := unsafe.OriginSend().AmountOf("ugnot")
	if amount <= 0 {
		panic("no ugnot sent; attach e.g. -send 1000000ugnot")
	}
	key := cur.Previous().Address().String()
	prev, _ := tips.Get(key).(int64)
	tips.Set(key, prev+amount)
}

// TotalFrom returns the total ugnot tipped by addr.
func TotalFrom(addr address) int64 {
	total, _ := tips.Get(addr.String()).(int64)
	return total
}

// Withdraw sends the realm's entire ugnot balance to the owner.
func Withdraw(cur realm) {
	if cur.Previous().Address() != owner {
		panic("only the owner can withdraw")
	}
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	bal := b.GetCoin(cur.Address(), "ugnot")
	if bal > 0 {
		b.SendCoins(cur.Address(), owner, chain.NewCoins(chain.NewCoin("ugnot", bal)))
	}
}
