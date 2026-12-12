package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

const (
	amount   int64 = 1000
	cooldown int64 = 10
)

var nextClaim avl.Tree // address string -> int64

// Claim sends 1000 ugnot to the caller, at most once per 10 blocks.
func Claim(cur realm) {
	caller := cur.Previous().Address()
	height := runtime.ChainHeight()
	if height < NextClaim(caller) {
		panic("too soon to claim again")
	}
	nextClaim.Set(caller.String(), height+cooldown)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{{Denom: "ugnot", Amount: amount}})
}

// NextClaim returns the block height from which addr may claim, or 0 if never claimed.
func NextClaim(addr address) int64 {
	v, ok := nextClaim.Get(addr.String()).(int64)
	if !ok {
		return 0
	}
	return v
}
