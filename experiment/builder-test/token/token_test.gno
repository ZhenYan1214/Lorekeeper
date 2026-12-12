package token_test

import (
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/p/nt/urequire/v0"
	"gno.land/r/buildertest/token"
)

var (
	alice = testutils.TestAddress("alice")
	bob   = testutils.TestAddress("bob")
	carol = testutils.TestAddress("carol")
)

func TestToken(cur realm, t *testing.T) {
	own := token.Owner()

	testing.SetRealm(testing.NewUserRealm(alice))
	uassert.AbortsContains(t, cur, "not owner", func() {
		token.Mint(cross(cur), alice, 100)
	})

	testing.SetRealm(testing.NewUserRealm(own))
	token.Mint(cross(cur), alice, 1000)
	urequire.Equal(t, int64(1000), token.BalanceOf(alice))
	urequire.Equal(t, int64(1000), token.TotalSupply())
	uassert.AbortsContains(t, cur, "cap exceeded", func() {
		token.Mint(cross(cur), alice, token.MaxSupply())
	})

	testing.SetRealm(testing.NewUserRealm(alice))
	token.Transfer(cross(cur), bob, 300)
	uassert.Equal(t, int64(700), token.BalanceOf(alice))
	uassert.Equal(t, int64(300), token.BalanceOf(bob))

	token.Approve(cross(cur), carol, 200)
	uassert.Equal(t, int64(200), token.Allowance(alice, carol))

	testing.SetRealm(testing.NewUserRealm(carol))
	token.TransferFrom(cross(cur), alice, carol, 150)
	uassert.Equal(t, int64(150), token.BalanceOf(carol))
	uassert.Equal(t, int64(50), token.Allowance(alice, carol))
	uassert.AbortsContains(t, cur, "", func() {
		token.TransferFrom(cross(cur), alice, carol, 100)
	})
}
