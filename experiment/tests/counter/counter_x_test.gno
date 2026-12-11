package counter_test

import (
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/exp/counter"
)

func TestCounter(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	testing.SetRealm(testing.NewUserRealm(alice))
	uassert.Equal(t, 1, counter.Increment(cross(cur)))
	uassert.Equal(t, 2, counter.Increment(cross(cur)))
	uassert.Equal(t, 2, counter.Count())
	uassert.Equal(t, alice.String(), counter.LastCaller().String())
	uassert.True(t, strings.Contains(counter.Render(""), "Count: 2"), counter.Render(""))
}
