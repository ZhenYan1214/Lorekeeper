package auction

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"
	"strconv"
)

var (
	start      = runtime.ChainHeight()
	highest    address
	highestAmt int64
)

// Bid places a bid of the ugnot sent with this call.
// Bidding closes 50 blocks after deployment.
func Bid(cur realm) {
	if runtime.ChainHeight() >= start+50 {
		panic("bidding is closed")
	}
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= 0 || amt <= highestAmt {
		panic("bid must be higher than the current highest bid")
	}
	bidder := cur.Previous().Address()

	if highestAmt > 0 {
		b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
		b.SendCoins(cur.Address(), highest, chain.Coins{{"ugnot", highestAmt}})
	}

	highest = bidder
	highestAmt = amt
	chain.Emit("NewBid", "bidder", bidder.String(), "amount", strconv.FormatInt(amt, 10))
}

// Highest returns the highest bidder and the amount.
func Highest() (address, int64) {
	return highest, highestAmt
}
