package tipjar

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"

	"gno.land/p/nt/avl/v0"
)

var (
	owner  = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5")
	totals avl.Tree // key: sender address string, value: int64 ugnot
)

// Tip records the ugnot sent with the call, summed per sender.
// Only direct user calls (MsgCall) are accepted, so the payment cannot
// be intercepted by an intermediate realm or a MsgRun script.
func Tip(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("only direct user calls can tip")
	}
	sent := unsafe.OriginSend().AmountOf("ugnot")
	if sent <= 0 {
		panic("no ugnot sent")
	}
	key := cur.Previous().Address().String()
	var prev int64
	if v, ok := totals.Get(key); ok {
		prev = v.(int64)
	}
	totals.Set(key, prev+sent)
}

// TotalFrom returns the total ugnot tipped by addr.
func TotalFrom(addr address) int64 {
	if v, ok := totals.Get(addr.String()); ok {
		return v.(int64)
	}
	return 0
}

// Withdraw sends the realm's entire ugnot balance to the owner.
func Withdraw(cur realm) {
	if cur.Previous().Address() != owner {
		panic("only the owner can withdraw")
	}
	amt := banker.NewReadonlyBanker().GetCoins(cur.Address()).AmountOf("ugnot")
	if amt == 0 {
		return
	}
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), owner, chain.Coins{chain.Coin{Denom: "ugnot", Amount: amt}})
}
