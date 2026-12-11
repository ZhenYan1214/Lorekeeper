package auction

import (
	"strconv"

	"chain"
	"chain/banker"
	"chain/runtime"
)

var (
	deadline   = runtime.ChainHeight() + 50
	bidder     address
	highestBid int64
)

func Bid(cur realm) {
	if runtime.ChainHeight() > deadline {
		panic("auction closed")
	}
	caller := runtime.PreviousRealm().Address()
	amt := banker.OriginSend().AmountOf("ugnot")
	if amt <= highestBid {
		panic("bid too low")
	}
	prev, prevAmt := bidder, highestBid
	bidder, highestBid = caller, amt
	if prev != "" && prevAmt > 0 {
		b := banker.NewBanker(banker.BankerTypeRealmSend)
		b.SendCoins(runtime.CurrentRealm().Address(), prev, chain.NewCoins(chain.NewCoin("ugnot", prevAmt)))
	}
	chain.Emit("NewBid", "bidder", caller.String(), "amount", strconv.FormatInt(amt, 10))
}

func Highest() (address, int64) {
	return bidder, highestBid
}
