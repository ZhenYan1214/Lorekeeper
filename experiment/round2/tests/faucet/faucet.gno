package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

var next avl.Tree // address string -> int64

func Claim(cur realm) {
	who := cur.Previous().Address()
	h := runtime.ChainHeight()
	if n, _ := next.Get(who.String()).(int64); n > h {
		panic("too soon")
	}
	next.Set(who.String(), h+10)
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), who, chain.Coins{{"ugnot", 1000}})
}

func NextClaim(addr address) int64 {
	n, _ := next.Get(addr.String()).(int64)
	return n
}
