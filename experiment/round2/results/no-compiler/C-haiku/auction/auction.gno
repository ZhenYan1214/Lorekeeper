package auction

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"
	"strconv"
)

const biddingBlocks = 50

var (
	start         = runtime.ChainHeight()
	highest       address
	highestAmount int64
)

// Bid records the ugnot sent with this call as the new highest bid.
func Bid(cur realm) {
	if runtime.ChainHeight() >= start+biddingBlocks {
		panic("bidding is closed")
	}
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= highestAmount {
		panic("bid must be higher than the current highest bid")
	}
	bidder := cur.Previous().Address()

	prevBidder := highest
	prevAmount := highestAmount
	highest = bidder
	highestAmount = amt

	if prevAmount > 0 {
		b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
		b.SendCoins(cur.Address(), prevBidder, chain.Coins{{"ugnot", prevAmount}})
	}

	chain.Emit("NewBid", "bidder", bidder.String(), "amount", strconv.FormatInt(amt, 10))
}

// Highest returns the highest bidder and the highest bid.
func Highest() (address, int64) {
	return highest, highestAmount
}
