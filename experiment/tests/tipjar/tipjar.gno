package tipjar

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

const owner = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5")

var totals avl.Tree

func Tip(cur realm) {
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= 0 {
		panic("send some ugnot")
	}
	who := cur.Previous().Address().String()
	prev, _ := totals.Get(who).(int64)
	totals.Set(who, prev+amt)
}

func TotalFrom(addr address) int64 {
	v, _ := totals.Get(addr.String()).(int64)
	return v
}

func Withdraw(cur realm) {
	if cur.Previous().Address() != owner {
		panic("only the owner")
	}
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	self := cur.Address()
	bal := b.GetCoins(self).AmountOf("ugnot")
	b.SendCoins(self, owner, chain.Coins{{"ugnot", bal}})
}
