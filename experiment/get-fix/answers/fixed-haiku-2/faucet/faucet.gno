package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

const (
	claimAmount = 1000 // ugnot per claim
	claimWait   = 10   // blocks between claims for the same address
)

// lastClaim maps an address (as string) to the block height of its last claim.
var lastClaim avl.Tree

// Claim sends 1000 ugnot from the realm to the caller. An address may claim
// again only from claimWait blocks after its previous claim.
func Claim(cur realm) {
	caller := cur.Previous().Address()
	height := runtime.ChainHeight()

	if last, ok := lastClaim.Get(caller.String()).(int64); ok {
		if height < last+claimWait {
			panic("too soon to claim again")
		}
	}
	lastClaim.Set(caller.String(), height)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{{Denom: "ugnot", Amount: claimAmount}})
}

// NextClaim returns the block height from which addr may claim again,
// or 0 if addr has never claimed.
func NextClaim(addr address) int64 {
	last, ok := lastClaim.Get(addr.String()).(int64)
	if !ok {
		return 0
	}
	return last + claimWait
}
