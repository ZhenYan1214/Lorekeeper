package auction

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"
	"strconv"
)

var (
	endHeight     int64
	highestBidder address
	highestAmount int64
)

func init() {
	endHeight = runtime.ChainHeight() + 50
}

func Bid(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("must be called by a user")
	}
	if runtime.ChainHeight() >= endHeight {
		panic("auction closed")
	}
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= highestAmount {
		panic("bid too low")
	}
	prevBidder, prevAmt := highestBidder, highestAmount
	bidder := cur.Previous().Address()
	highestBidder, highestAmount = bidder, amt
	if prevAmt > 0 {
		b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
		b.SendCoins(cur.Address(), prevBidder, chain.Coins{{Denom: "ugnot", Amount: prevAmt}})
	}
	chain.Emit("NewBid", "bidder", bidder.String(), "amount", strconv.FormatInt(amt, 10))
}

func Highest() (address, int64) {
	return highestBidder, highestAmount
}
