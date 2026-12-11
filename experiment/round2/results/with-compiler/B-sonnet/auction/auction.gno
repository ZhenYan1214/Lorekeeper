package auction

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"
	"strconv"
)

var (
	endHeight     = runtime.ChainHeight() + 50
	highestBidder address
	highestAmount int64
)

func Bid(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("direct user call only")
	}
	if runtime.ChainHeight() > endHeight {
		panic("auction closed")
	}
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= highestAmount {
		panic("bid too low")
	}
	bidder := cur.Previous().Address()
	prev, prevAmt := highestBidder, highestAmount
	highestBidder, highestAmount = bidder, amt
	if prevAmt > 0 {
		b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
		b.SendCoins(cur.Address(), prev, chain.NewCoins(chain.NewCoin("ugnot", prevAmt)))
	}
	chain.Emit("NewBid", "bidder", bidder.String(), "amount", strconv.FormatInt(amt, 10))
}

func Highest() (address, int64) {
	return highestBidder, highestAmount
}
