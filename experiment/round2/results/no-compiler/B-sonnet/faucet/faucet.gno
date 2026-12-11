package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

var next avl.Tree // address string -> int64

func Claim(cur realm) {
	caller := cur.Previous().Address()
	h := runtime.ChainHeight()
	if h < NextClaim(caller) {
		panic("too soon")
	}
	next.Set(caller.String(), h+10)
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{{Denom: "ugnot", Amount: 1000}})
}

func NextClaim(addr address) int64 {
	v, ok := next.Get(addr.String())
	if !ok {
		return 0
	}
	return v.(int64)
}
