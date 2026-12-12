package dao_test

import (
	"chain"
	"chain/banker"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/p/nt/urequire/v0"
	"gno.land/r/buildertest/dao"
)

var (
	founder = address("g1wymu47drhr0kuq2098m792lytgtj2nyx77yrsm")
	alice   = testutils.TestAddress("alice")
	bob     = testutils.TestAddress("bob")
	mallory = testutils.TestAddress("mallory")
	daoAddr = chain.PackageAddress("gno.land/r/buildertest/dao")
)

var called int

func TestDAO(cur realm, t *testing.T) {
	// founder proposes adding alice
	testing.SetRealm(testing.NewUserRealm(founder))
	id := dao.Propose(cross(cur), "add alice", dao.KindAddMember, alice, 0)
	dao.Vote(cross(cur), id, true)
	uassert.AbortsContains(t, cur, "already voted", func() { dao.Vote(cross(cur), id, true) })
	uassert.AbortsContains(t, cur, "voting still open", func() { dao.Execute(cross(cur), id) })

	testing.SetRealm(testing.NewUserRealm(mallory))
	uassert.AbortsContains(t, cur, "not a member", func() { dao.Vote(cross(cur), id, false) })

	testing.SkipHeights(101)
	testing.SetRealm(testing.NewUserRealm(founder))
	uassert.AbortsContains(t, cur, "voting closed", func() { dao.Vote(cross(cur), id, false) })
	testing.SetRealm(testing.NewUserRealm(mallory)) // anyone can execute
	dao.Execute(cross(cur), id)
	urequire.True(t, dao.IsMember(alice))
	urequire.Equal(t, 2, dao.MemberCount())
	uassert.AbortsContains(t, cur, "already executed", func() { dao.Execute(cross(cur), id) })

	// spend proposal: fund the treasury first
	testing.SetRealm(testing.NewUserRealm(bob))
	testing.SetOriginSend(chain.NewCoins(chain.NewCoin("ugnot", 5000)))
	testing.IssueCoins(daoAddr, chain.NewCoins(chain.NewCoin("ugnot", 5000)))
	dao.Deposit(cross(cur))
	testing.SetOriginSend(nil)

	testing.SetRealm(testing.NewUserRealm(alice))
	sid := dao.Propose(cross(cur), "pay bob", dao.KindSpend, bob, 3000)
	dao.Vote(cross(cur), sid, true)
	testing.SetRealm(testing.NewUserRealm(founder))
	dao.Vote(cross(cur), sid, true)
	testing.SkipHeights(101)
	dao.Execute(cross(cur), sid)
	bal := banker.NewReadonlyBanker().GetCoins(bob).AmountOf("ugnot")
	uassert.Equal(t, int64(3000), bal)

	// failing proposal
	nid := dao.Propose(cross(cur), "remove alice", dao.KindRemoveMember, alice, 0)
	dao.Vote(cross(cur), nid, true)
	testing.SetRealm(testing.NewUserRealm(alice))
	dao.Vote(cross(cur), nid, false)
	testing.SkipHeights(101)
	uassert.AbortsContains(t, cur, "did not pass", func() { dao.Execute(cross(cur), nid) })

	// callback proposal from code
	testing.SetRealm(testing.NewUserRealm(founder))
	cid := dao.ProposeCall(cross(cur), "bump", func(cur realm) { called++ })
	dao.Vote(cross(cur), cid, true)
	testing.SetRealm(testing.NewUserRealm(alice))
	dao.Vote(cross(cur), cid, true)
	testing.SkipHeights(101)
	dao.Execute(cross(cur), cid)
	uassert.Equal(t, 1, called)
}
