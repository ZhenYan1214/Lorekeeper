package auction

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"
	"strconv"
)

var (
	start   = runtime.ChainHeight()
	bidder  address
	highest int64
)

func Bid(cur realm) {
	if runtime.ChainHeight() > start+50 {
		panic("auction closed")
	}
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= highest {
		panic("bid too low")
	}
	who := cur.Previous().Address()
	prevBidder, prevAmt := bidder, highest
	bidder, highest = who, amt
	if prevAmt > 0 {
		b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
		b.SendCoins(cur.Address(), prevBidder, chain.Coins{{"ugnot", prevAmt}})
	}
	chain.Emit("NewBid", "bidder", who.String(), "amount", strconv.FormatInt(amt, 10))
}

func Highest() (address, int64) {
	return bidder, highest
}
