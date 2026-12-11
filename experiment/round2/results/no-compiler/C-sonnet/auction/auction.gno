package auction

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"
	"strconv"
)

var (
	deployed   = runtime.ChainHeight()
	highBidder address
	highAmount int64
)

func Bid(cur realm) {
	if runtime.ChainHeight() > deployed+50 {
		panic("bidding closed")
	}
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= highAmount {
		panic("bid too low")
	}
	who := cur.Previous().Address()
	prevBidder, prevAmt := highBidder, highAmount
	highBidder, highAmount = who, amt
	if prevAmt > 0 {
		b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
		b.SendCoins(cur.Address(), prevBidder, chain.Coins{{"ugnot", prevAmt}})
	}
	chain.Emit("NewBid", "bidder", who.String(), "amount", strconv.FormatInt(amt, 10))
}

func Highest() (address, int64) {
	return highBidder, highAmount
}
