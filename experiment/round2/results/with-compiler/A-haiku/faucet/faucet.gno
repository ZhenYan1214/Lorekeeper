package faucet

import (
	"std"
)

const (
	claimAmount   int64 = 1000
	claimInterval int64 = 10
)

var nextClaims = map[std.Address]int64{}

// Claim sends 1000 ugnot from the realm to the caller, at most once per 10 blocks.
func Claim(cur realm) {
	caller := std.GetOrigCaller()
	h := std.GetHeight()
	if next, ok := nextClaims[caller]; ok && h < next {
		panic("too soon to claim again")
	}
	nextClaims[caller] = h + claimInterval
	banker := std.NewBanker(std.BankerTypeRealmSend)
	banker.SendCoins(std.CurrentRealm().Addr(), caller, std.Coins{std.Coin{Denom: "ugnot", Amount: claimAmount}})
}

// NextClaim returns the block height from which addr may claim again, or 0 if it never claimed.
func NextClaim(addr std.Address) int64 {
	return nextClaims[addr]
}
