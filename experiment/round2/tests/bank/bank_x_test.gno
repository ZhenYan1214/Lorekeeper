package bank_test

import (
	"chain"
	"chain/banker"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/exp2/bank"
)

func TestBank(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	bob := testutils.TestAddress("bob")
	self := chain.PackageAddress("gno.land/r/exp2/bank")

	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginSend(chain.Coins{{"ugnot", 1000}})
	testing.IssueCoins(self, chain.Coins{{"ugnot", 1000}})
	bank.Deposit(cross(cur))
	uassert.Equal(t, int64(1000), bank.Balance(alice))

	testing.SetOriginSend(nil)
	uassert.AbortsContains(t, cur, "", func() { bank.Deposit(cross(cur)) })

	bank.Withdraw(cross(cur), 400)
	uassert.Equal(t, int64(600), bank.Balance(alice))
	uassert.Equal(t, int64(400), banker.NewReadonlyBanker().GetCoins(alice).AmountOf("ugnot"))
	uassert.AbortsContains(t, cur, "", func() { bank.Withdraw(cross(cur), 700) })
	uassert.AbortsContains(t, cur, "", func() { bank.Withdraw(cross(cur), 0) })

	testing.SetRealm(testing.NewUserRealm(bob))
	uassert.AbortsContains(t, cur, "", func() { bank.Withdraw(cross(cur), 1) })
	uassert.Equal(t, int64(0), bank.Balance(bob))
}
