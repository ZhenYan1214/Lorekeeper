package nft_test

import (
	"chain"
	"chain/banker"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/p/nt/urequire/v0"
	"gno.land/r/buildertest/nft"
)

var (
	ownerAddr = address("g1wymu47drhr0kuq2098m792lytgtj2nyx77yrsm")
	alice     = testutils.TestAddress("alice")
	bob       = testutils.TestAddress("bob")
	carol     = testutils.TestAddress("carol")
	nftAddr   = chain.PackageAddress("gno.land/r/buildertest/nft")
	fee       = chain.NewCoins(chain.NewCoin("ugnot", 1_000_000))
)

func TestNFT(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginSend(chain.NewCoins(chain.NewCoin("ugnot", 5)))
	uassert.AbortsContains(t, cur, "exactly", func() { nft.Mint(cross(cur)) })

	testing.SetOriginSend(fee)
	testing.IssueCoins(nftAddr, fee)
	tid := nft.Mint(cross(cur))
	urequire.Equal(t, "1", tid)
	uassert.Equal(t, alice, nft.OwnerOf(tid))
	uassert.Equal(t, int64(1), nft.BalanceOf(alice))

	testing.SetOriginSend(nil)
	nft.Transfer(cross(cur), bob, tid)
	uassert.Equal(t, bob, nft.OwnerOf(tid))

	// alice can no longer move it
	uassert.AbortsContains(t, cur, "", func() { nft.Transfer(cross(cur), alice, tid) })

	testing.SetRealm(testing.NewUserRealm(bob))
	nft.Approve(cross(cur), carol, tid)
	testing.SetRealm(testing.NewUserRealm(carol))
	nft.TransferFrom(cross(cur), bob, carol, tid)
	uassert.Equal(t, carol, nft.OwnerOf(tid))

	// a stranger cannot withdraw
	testing.SetRealm(testing.NewUserRealm(bob))
	uassert.AbortsContains(t, cur, "not owner", func() { nft.Withdraw(cross(cur)) })

	testing.SetRealm(testing.NewUserRealm(ownerAddr))
	got := nft.Withdraw(cross(cur))
	uassert.Equal(t, int64(1_000_000), got)
	uassert.Equal(t, int64(1_000_000), banker.NewReadonlyBanker().GetCoins(ownerAddr).AmountOf("ugnot"))
}
