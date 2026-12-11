package guestbook_test

import (
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/exp/guestbook"
)

func TestGuestbook(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	bob := testutils.TestAddress("bob")
	testing.SetRealm(testing.NewUserRealm(alice))
	guestbook.Sign(cross(cur), "hello from alice")
	testing.SetRealm(testing.NewUserRealm(bob))
	guestbook.Sign(cross(cur), "hi from bob")
	uassert.Equal(t, 2, guestbook.Count())

	out := guestbook.Render("")
	a := strings.Index(out, "hello from alice")
	b := strings.Index(out, "hi from bob")
	uassert.True(t, a >= 0 && b >= 0, out)
	uassert.True(t, b < a, "newest first: "+out)
	uassert.True(t, strings.Contains(out, alice.String()), out)

	uassert.AbortsContains(t, cur, "", func() { guestbook.Sign(cross(cur), "") })
	uassert.AbortsContains(t, cur, "", func() { guestbook.Sign(cross(cur), strings.Repeat("x", 141)) })
	guestbook.Sign(cross(cur), strings.Repeat("y", 140))
	uassert.Equal(t, 3, guestbook.Count())
}
