package tipjar

import (
	"std"

	"chain/banker"
)

const owner std.Address = "g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5"

var totals = map[std.Address]int64{}

// Tip records the ugnot sent with this call, summed per sender.
func Tip() {
	sent := std.GetOrigSend().AmountOf("ugnot")
	if sent <= 0 {
		panic("no ugnot sent")
	}
	sender := std.OriginCaller()
	totals[sender] += sent
}

// TotalFrom returns the total ugnot tipped by addr.
func TotalFrom(addr std.Address) int64 {
	return totals[addr]
}

// Withdraw sends the realm's entire ugnot balance to the owner.
func Withdraw() {
	caller := std.PrevRealm().Addr()
	if caller != owner {
		panic("only the owner may withdraw")
	}

	realm := std.CurrentRealm().Addr()
	bal := banker.NewBanker(banker.BankerTypeReadonly).GetCoins(realm).AmountOf("ugnot")
	if bal <= 0 {
		panic("nothing to withdraw")
	}

	banker.NewBanker(banker.BankerTypeRealmSend).SendCoins(
		realm,
		owner,
		std.Coins{std.NewCoin("ugnot", bal)},
	)
}
