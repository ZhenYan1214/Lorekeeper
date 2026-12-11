package auction

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"strconv"
)

const duration int64 = 50

var (
	deployedAt    = runtime.ChainHeight()
	highestBidder address
	highestAmount int64
)

func sentUgnot() int64 {
	var total int64
	for _, c := range runtime.OriginSend() {
		if c.Denom == "ugnot" {
			total += c.Amount
		}
	}
	return total
}

// Bid places a bid of the ugnot sent with the call.
func Bid() {
	if runtime.ChainHeight() >= deployedAt+duration {
		panic("bidding closed")
	}
	amt := sentUgnot()
	if amt <= highestAmount {
		panic("bid must be higher than the current highest bid")
	}
	bidder := runtime.OriginCaller()
	prevBidder, prevAmt := highestBidder, highestAmount
	highestBidder = bidder
	highestAmount = amt

	if prevAmt > 0 {
		pkg := runtime.CurrentRealm().Address()
		banker.NewBanker(banker.BankerTypeRealmSend).SendCoins(pkg, prevBidder, chain.Coins{chain.Coin{Denom: "ugnot", Amount: prevAmt}})
	}
	chain.Emit("NewBid", "bidder", string(bidder), "amount", strconv.FormatInt(amt, 10))
}

// Highest returns the current highest bidder and amount.
func Highest() (address, int64) {
	return highestBidder, highestAmount
}
