package faucet_test

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/exp2/faucet"
)

func TestFaucet(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	bob := testutils.TestAddress("bob")
	testing.IssueCoins(chain.PackageAddress("gno.land/r/exp2/faucet"), chain.Coins{{"ugnot", 5000}})
	bal := func(a address) int64 { return banker.NewReadonlyBanker().GetCoins(a).AmountOf("ugnot") }

	testing.SetRealm(testing.NewUserRealm(alice))
	h := runtime.ChainHeight()
	faucet.Claim(cross(cur))
	uassert.Equal(t, int64(1000), bal(alice))
	uassert.Equal(t, h+10, faucet.NextClaim(alice))
	uassert.AbortsContains(t, cur, "", func() { faucet.Claim(cross(cur)) })

	testing.SkipHeights(9)
	uassert.AbortsContains(t, cur, "", func() { faucet.Claim(cross(cur)) })
	testing.SkipHeights(1)
	faucet.Claim(cross(cur))
	uassert.Equal(t, int64(2000), bal(alice))
	uassert.Equal(t, int64(0), faucet.NextClaim(bob))
}
