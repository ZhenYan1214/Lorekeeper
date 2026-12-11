package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"
)

const (
	claimAmount = 1000
	cooldown    = 10
)

// nextClaims maps an address to the first block height it may claim again.
var nextClaims = make(map[address]int64)

// Claim sends 1000 ugnot from the realm to the caller, at most once per 10 blocks.
func Claim(cur realm) {
	caller := cur.Previous().Address()
	h := runtime.ChainHeight()
	if h < nextClaims[caller] {
		panic("too soon to claim again")
	}
	nextClaims[caller] = h + cooldown
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	b.SendCoins(cur.Address(), caller, chain.Coins{{Denom: "ugnot", Amount: claimAmount}})
}

// NextClaim returns the height from which addr may claim again, or 0 if it never claimed.
func NextClaim(addr address) int64 {
	return nextClaims[addr]
}
