package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

const (
	claimAmount   int64 = 1000
	claimInterval int64 = 10
)

// nextClaims maps an address string to the block height from which it may
// claim again. Addresses that never claimed have no entry.
var nextClaims avl.Tree

// Claim sends 1000 ugnot from the realm to the caller, at most once every 10 blocks.
func Claim(cur realm) {
	caller := cur.Previous().Address()
	height := runtime.ChainHeight()
	if nextClaims.Has(caller.String()) {
		if height < nextClaims.Get(caller.String()).(int64) {
			panic("too soon to claim again")
		}
	}
	nextClaims.Set(caller.String(), height+claimInterval)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{{Denom: "ugnot", Amount: claimAmount}})
}

// NextClaim returns the block height from which addr may claim again, or 0 if it never claimed.
func NextClaim(addr address) int64 {
	if !nextClaims.Has(addr.String()) {
		return 0
	}
	return nextClaims.Get(addr.String()).(int64)
}
