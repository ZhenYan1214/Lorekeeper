package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"
)

var next = map[address]int64{}

func Claim(cur realm) {
	caller := cur.Previous().Address()
	h := runtime.ChainHeight()
	if h < next[caller] {
		panic("too soon")
	}
	next[caller] = h + 10
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.NewCoins(chain.NewCoin("ugnot", 1000)))
}

func NextClaim(addr address) int64 {
	return next[addr]
}
