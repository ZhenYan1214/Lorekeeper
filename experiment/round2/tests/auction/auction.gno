package auction

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"
	"strconv"
)

var (
	closesAt = runtime.ChainHeight() + 50
	bidder   address
	amount   int64
)

func Bid(cur realm) {
	if runtime.ChainHeight() > closesAt {
		panic("auction closed")
	}
	amt := unsafe.OriginSend().AmountOf("ugnot")
	if amt <= amount {
		panic("bid too low")
	}
	if amount > 0 {
		b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
		b.SendCoins(cur.Address(), bidder, chain.Coins{{"ugnot", amount}})
	}
	bidder = cur.Previous().Address()
	amount = amt
	chain.Emit("NewBid", "bidder", bidder.String(), "amount", strconv.FormatInt(amt, 10))
}

func Highest() (address, int64) { return bidder, amount }
