package auction_test

import (
	"chain"
	"chain/banker"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/exp2/auction"
)

func TestAuction(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	bob := testutils.TestAddress("bob")
	carol := testutils.TestAddress("carol")
	self := chain.PackageAddress("gno.land/r/exp2/auction")

	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginSend(chain.Coins{{"ugnot", 100}})
	testing.IssueCoins(self, chain.Coins{{"ugnot", 100}})
	auction.Bid(cross(cur))

	testing.SetRealm(testing.NewUserRealm(bob))
	testing.SetOriginSend(chain.Coins{{"ugnot", 100}})
	uassert.AbortsContains(t, cur, "", func() { auction.Bid(cross(cur)) })

	testing.SetOriginSend(chain.Coins{{"ugnot", 150}})
	testing.IssueCoins(self, chain.Coins{{"ugnot", 150}})
	auction.Bid(cross(cur))
	who, amt := auction.Highest()
	uassert.Equal(t, bob, who)
	uassert.Equal(t, int64(150), amt)
	uassert.Equal(t, int64(100), banker.NewReadonlyBanker().GetCoins(alice).AmountOf("ugnot"), "alice refunded")

	testing.SkipHeights(51)
	testing.SetRealm(testing.NewUserRealm(carol))
	testing.SetOriginSend(chain.Coins{{"ugnot", 200}})
	uassert.AbortsContains(t, cur, "", func() { auction.Bid(cross(cur)) })
}
