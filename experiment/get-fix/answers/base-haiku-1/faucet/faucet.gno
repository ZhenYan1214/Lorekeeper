package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

const (
	denom         = "ugnot"
	claimAmount   int64 = 1000
	claimInterval int64 = 10
)

// lastClaim maps an address (as string) to the block height of its last claim.
var lastClaim avl.Tree

// Claim sends claimAmount ugnot from the realm to the caller. An address
// may claim again only claimInterval blocks after its last claim.
func Claim(cur realm) {
	caller := cur.Previous().Address()
	key := caller.String()
	now := int64(runtime.ChainHeight())

	if v, ok := lastClaim.Get(key); ok {
		if now < v.(int64)+claimInterval {
			panic("faucet: too soon to claim again")
		}
	}
	lastClaim.Set(key, now)

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{chain.Coin{Denom: denom, Amount: claimAmount}})
}

// NextClaim returns the block height from which addr may claim again,
// or 0 if addr has never claimed.
func NextClaim(addr address) int64 {
	v, ok := lastClaim.Get(addr.String())
	if !ok {
		return 0
	}
	return v.(int64) + claimInterval
}
