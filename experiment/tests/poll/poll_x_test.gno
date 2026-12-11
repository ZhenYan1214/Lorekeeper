package poll_test

import (
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/exp/poll"
)

func TestPoll(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	bob := testutils.TestAddress("bob")
	carol := testutils.TestAddress("carol")

	testing.SetRealm(testing.NewUserRealm(alice))
	poll.Vote(cross(cur), "yes")
	uassert.AbortsContains(t, cur, "", func() { poll.Vote(cross(cur), "no") })

	testing.SetRealm(testing.NewUserRealm(bob))
	uassert.AbortsContains(t, cur, "", func() { poll.Vote(cross(cur), "maybe") })
	poll.Vote(cross(cur), "no")

	testing.SkipHeights(101)
	testing.SetRealm(testing.NewUserRealm(carol))
	uassert.AbortsContains(t, cur, "", func() { poll.Vote(cross(cur), "yes") })

	yes, no := poll.Tally()
	uassert.Equal(t, 1, yes)
	uassert.Equal(t, 1, no)
}
