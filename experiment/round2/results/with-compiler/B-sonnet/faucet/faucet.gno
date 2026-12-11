package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

const (
	amount   = 1000
	cooldown = 10
)

var next avl.Tree // address string -> int64

func Claim(cur realm) {
	caller := cur.Previous().Address()
	h := runtime.ChainHeight()
	if h < NextClaim(caller) {
		panic("too soon")
	}
	next.Set(caller.String(), h+cooldown)
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.NewCoins(chain.NewCoin("ugnot", amount)))
}

func NextClaim(addr address) int64 {
	v := next.Get(addr.String())
	if v == nil {
		return 0
	}
	return v.(int64)
}
