package tipjar_test

import (
	"chain"
	"chain/banker"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/exp/tipjar"
)

func TestTipjar(cur realm, t *testing.T) {
	owner := address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5")
	alice := testutils.TestAddress("alice")
	jar := chain.PackageAddress("gno.land/r/exp/tipjar")

	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginSend(chain.Coins{{"ugnot", 500}})
	testing.IssueCoins(jar, chain.Coins{{"ugnot", 500}})
	tipjar.Tip(cross(cur))
	testing.SetOriginSend(chain.Coins{{"ugnot", 250}})
	testing.IssueCoins(jar, chain.Coins{{"ugnot", 250}})
	tipjar.Tip(cross(cur))
	uassert.Equal(t, int64(750), tipjar.TotalFrom(alice))

	testing.SetOriginSend(nil)
	uassert.AbortsContains(t, cur, "", func() { tipjar.Tip(cross(cur)) })
	uassert.AbortsContains(t, cur, "", func() { tipjar.Withdraw(cross(cur)) })

	testing.SetRealm(testing.NewUserRealm(owner))
	tipjar.Withdraw(cross(cur))
	b := banker.NewReadonlyBanker()
	uassert.Equal(t, int64(750), b.GetCoins(owner).AmountOf("ugnot"))
	uassert.Equal(t, int64(0), b.GetCoins(jar).AmountOf("ugnot"))
}
