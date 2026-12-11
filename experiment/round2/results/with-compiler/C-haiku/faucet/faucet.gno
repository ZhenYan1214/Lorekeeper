package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

const (
	claimAmount = 1000
	cooldown    = 10
)

// lastClaim: address string -> int64 block height of the last claim
var lastClaim avl.Tree

// Claim sends 1000 ugnot from the realm to the caller.
func Claim(cur realm) {
	caller := cur.Previous().Address()
	key := caller.String()
	h := runtime.ChainHeight()
	if lastClaim.Has(key) {
		last := lastClaim.Get(key).(int64)
		if h < last+cooldown {
			panic("too soon to claim again")
		}
	}
	lastClaim.Set(key, h)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{{"ugnot", claimAmount}})
}

// NextClaim returns the height from which addr may claim again, or 0 if it never claimed.
func NextClaim(addr address) int64 {
	key := addr.String()
	if !lastClaim.Has(key) {
		return 0
	}
	return lastClaim.Get(key).(int64) + cooldown
}
