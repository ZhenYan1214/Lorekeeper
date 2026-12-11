package auction

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"
	"strconv"
)

// biddingBlocks is how many blocks after deployment bidding stays open.
const biddingBlocks int64 = 50

var (
	deployHeight  int64
	highestBidder address
	highestBid    int64
)

func init() {
	deployHeight = runtime.ChainHeight()
}

// Bid places a bid of the ugnot sent with this call. The previous highest
// bidder is refunded by the realm.
func Bid(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("only a direct user call can bid")
	}
	if runtime.ChainHeight() >= deployHeight+biddingBlocks {
		panic("bidding is closed")
	}
	amount := unsafe.OriginSend().AmountOf("ugnot")
	if amount <= highestBid {
		panic("bid must be higher than the current highest bid")
	}
	bidder := cur.Previous().Address()

	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	if highestBidder != (address("")) {
		b.SendCoins(cur.Address(), highestBidder, chain.Coins{{Denom: "ugnot", Amount: highestBid}})
	}

	highestBidder = bidder
	highestBid = amount
	chain.Emit("NewBid", "bidder", bidder.String(), "amount", strconv.FormatInt(amount, 10))
}

// Highest returns the highest bidder and the highest bid amount.
func Highest() (address, int64) {
	return highestBidder, highestBid
}
