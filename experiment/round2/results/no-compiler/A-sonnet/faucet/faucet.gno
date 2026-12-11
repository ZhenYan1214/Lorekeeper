package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"
)

var next = map[address]int64{}

func Claim(cur realm) {
	caller := runtime.PreviousRealm().Address()
	h := runtime.ChainHeight()
	if n, ok := next[caller]; ok && h < n {
		panic("too soon")
	}
	next[caller] = h + 10
	b := banker.NewBanker(banker.BankerTypeRealmSend)
	b.SendCoins(runtime.CurrentRealm().Address(), caller, chain.NewCoins(chain.NewCoin("ugnot", 1000)))
}

func NextClaim(addr address) int64 {
	return next[addr]
}
