package auction

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"
	"strconv"
)

// Bidding closes 50 blocks after deployment.
const biddingBlocks = 50

var (
	closeHeight   int64
	highestBidder address
	highestAmount int64
)

func init() {
	closeHeight = runtime.ChainHeight() + biddingBlocks
}

// Bid places a bid of the ugnot sent with this call.
func Bid(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("bid must be a direct user call")
	}
	if runtime.ChainHeight() > closeHeight {
		panic("bidding is closed")
	}
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= highestAmount {
		panic("bid must be higher than the current highest bid")
	}
	bidder := cur.Previous().Address()
	prevBidder, prevAmount := highestBidder, highestAmount
	highestBidder = bidder
	highestAmount = amt

	if prevAmount > 0 {
		b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
		b.SendCoins(cur.Address(), prevBidder, chain.Coins{{Denom: "ugnot", Amount: prevAmount}})
	}
	chain.Emit("NewBid", "bidder", bidder.String(), "amount", strconv.FormatInt(amt, 10))
}

// Highest returns the highest bidder and the highest bid.
func Highest() (address, int64) {
	return highestBidder, highestAmount
}
