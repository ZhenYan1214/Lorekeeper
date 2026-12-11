package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

const (
	claimAmount = 1000
	claimWait   = 10
)

var nextClaims avl.Tree // address string -> int64 (block height)

// Claim sends 1000 ugnot from the realm to the caller.
func Claim(cur realm) {
	who := cur.Previous().Address()
	h := runtime.ChainHeight()
	if h < NextClaim(who) {
		panic("too soon to claim again")
	}
	nextClaims.Set(who.String(), h+claimWait)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), who, chain.Coins{{"ugnot", claimAmount}})
}

// NextClaim returns the block height from which addr may claim again, or 0.
func NextClaim(addr address) int64 {
	v, _ := nextClaims.Get(addr.String()).(int64)
	return v
}
