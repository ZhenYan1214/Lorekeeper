package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

const (
	claimAmount int64 = 1000
	cooldown    int64 = 10
)

// lastClaim maps an address (as string) to the block height of its last claim.
var lastClaim avl.Tree

// Claim sends 1000 ugnot from the realm to the caller. An address may claim
// again only from 10 blocks after its last claim.
func Claim(cur realm) {
	caller := cur.Previous().Address()
	key := caller.String()
	height := runtime.ChainHeight()

	if lastClaim.Has(key) {
		last := lastClaim.Get(key).(int64)
		if height < last+cooldown {
			panic("too soon to claim again")
		}
	}
	lastClaim.Set(key, height)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{chain.Coin{Denom: "ugnot", Amount: claimAmount}})
}

// NextClaim returns the block height from which addr may claim again, or 0
// if addr has never claimed.
func NextClaim(addr address) int64 {
	key := addr.String()
	if !lastClaim.Has(key) {
		return 0
	}
	return lastClaim.Get(key).(int64) + cooldown
}
