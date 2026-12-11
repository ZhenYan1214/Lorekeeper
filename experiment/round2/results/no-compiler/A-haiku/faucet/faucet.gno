package faucet

import (
	"chain"
	"chain/banker"
	"chain/runtime"
)

const (
	claimAmount int64 = 1000
	cooldown    int64 = 10
)

// nextAllowed maps an address to the first block height it may claim again.
var nextAllowed = map[address]int64{}

// Claim sends 1000 ugnot from the realm to the caller.
func Claim() {
	caller := runtime.OriginCaller()
	h := runtime.ChainHeight()
	if h < nextAllowed[caller] {
		panic("too soon to claim again")
	}
	nextAllowed[caller] = h + cooldown
	pkg := runtime.CurrentRealm().Address()
	banker.NewBanker(banker.BankerTypeRealmSend).SendCoins(pkg, caller, chain.Coins{chain.Coin{Denom: "ugnot", Amount: claimAmount}})
}

// NextClaim returns the block height from which addr may claim again, or 0.
func NextClaim(addr address) int64 {
	return nextAllowed[addr]
}
