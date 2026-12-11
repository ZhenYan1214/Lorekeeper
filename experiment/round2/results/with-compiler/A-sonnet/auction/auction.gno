package auction

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"strconv"
)

var (
	deadline   = runtime.ChainHeight() + 50
	highBidder address
	highAmount int64
)

func Bid(cur realm) {
	if runtime.ChainHeight() > deadline {
		panic("auction closed")
	}
	rb := banker.NewBanker(banker.BankerTypeReadonly, cur)
	amt := rb.GetCoins(cur.Address()).AmountOf("ugnot") - highAmount
	if amt <= highAmount {
		panic("bid too low")
	}
	caller := cur.Previous().Address()
	prevB, prevA := highBidder, highAmount
	highBidder, highAmount = caller, amt
	if prevA > 0 {
		b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
		b.SendCoins(cur.Address(), prevB, chain.NewCoins(chain.NewCoin("ugnot", prevA)))
	}
	chain.Emit("NewBid", "bidder", caller.String(), "amount", strconv.FormatInt(amt, 10))
}

func Highest() (address, int64) {
	return highBidder, highAmount
}
