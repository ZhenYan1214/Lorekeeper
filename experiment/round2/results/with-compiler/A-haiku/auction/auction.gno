package auction

import (
	"std"
	"strconv"

	"chain"
)

const biddingBlocks = 50

var (
	startHeight = std.GetHeight()
	highestBidder std.Address
	highestBid    int64
)

// Bid places a bid of the ugnot sent with the call.
func Bid(cur realm) {
	if std.GetHeight() > startHeight+biddingBlocks {
		panic("bidding is closed")
	}
	amt := std.GetOrigSend().AmountOf("ugnot")
	if amt <= highestBid {
		panic("bid must be higher than the current highest bid")
	}
	caller := std.GetOrigCaller()
	prevBidder := highestBidder
	prevBid := highestBid
	highestBidder = caller
	highestBid = amt
	if prevBidder != "" && prevBid > 0 {
		banker := std.NewBanker(std.BankerTypeRealmSend)
		banker.SendCoins(std.CurrentRealm().Addr(), prevBidder, std.Coins{std.Coin{Denom: "ugnot", Amount: prevBid}})
	}
	chain.Emit("NewBid", "bidder", string(caller), "amount", strconv.Itoa(int(amt)))
}

// Highest returns the highest bidder and the highest bid.
func Highest() (std.Address, int64) {
	return highestBidder, highestBid
}
