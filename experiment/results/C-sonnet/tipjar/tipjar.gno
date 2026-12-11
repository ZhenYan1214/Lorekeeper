package tipjar

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

const owner = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5")

var tips avl.Tree // sender address string -> int64 ugnot

// Tip records the ugnot attached to the call, per sender.
func Tip(cur realm) {
	runtime.AssertOriginCall() // coins attached to the tx must have been sent to this call
	amount := unsafe.OriginSend().AmountOf("ugnot")
	if amount <= 0 {
		panic("no ugnot sent")
	}
	from := cur.Previous().Address().String()
	prev, _ := tips.Get(from).(int64)
	tips.Set(from, prev+amount)
}

// TotalFrom returns the total ugnot tipped by addr.
func TotalFrom(addr address) int64 {
	v, _ := tips.Get(addr.String()).(int64)
	return v
}

// Withdraw sends the realm's whole ugnot balance to the owner.
func Withdraw(cur realm) {
	if cur.Previous().Address() != owner {
		panic("only the owner can withdraw")
	}
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	bal := b.GetCoin(cur.Address(), "ugnot")
	if bal == 0 {
		panic("nothing to withdraw")
	}
	b.SendCoins(cur.Address(), owner, chain.NewCoins(chain.NewCoin("ugnot", bal)))
}
