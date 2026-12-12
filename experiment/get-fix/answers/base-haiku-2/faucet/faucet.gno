package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

const (
	claimAmount   int64 = 1000 // ugnot sent per claim
	claimInterval int64 = 10   // blocks between claims per address
)

// lastClaim maps an address (as string) to the block height of its
// most recent claim (int64).
var lastClaim avl.Tree

// Claim sends 1000 ugnot from the realm to the caller. An address may
// claim again only claimInterval blocks after its last claim. Panics
// if it is too soon.
func Claim(cur realm) {
	caller := cur.Previous().Address()
	key := caller.String()
	now := runtime.ChainHeight()

	if lastClaim.Has(key) {
		last := lastClaim.Get(key).(int64)
		if now < last+claimInterval {
			panic("too soon to claim again")
		}
	}
	lastClaim.Set(key, now)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{{Denom: "ugnot", Amount: claimAmount}})
}

// NextClaim returns the block height from which addr may claim again,
// or 0 if it never claimed.
func NextClaim(addr address) int64 {
	key := addr.String()
	if !lastClaim.Has(key) {
		return 0
	}
	return lastClaim.Get(key).(int64) + claimInterval
}
