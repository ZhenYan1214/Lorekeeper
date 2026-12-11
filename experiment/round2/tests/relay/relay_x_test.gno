package relay_test

import (
	"chain"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/exp2/counterlib"
	"gno.land/r/exp2/relay"
)

func TestRelay(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	testing.SetRealm(testing.NewUserRealm(alice))
	uassert.Equal(t, 1, relay.Bump(cross(cur)))
	uassert.Equal(t, 2, relay.Bump(cross(cur)))
	uassert.Equal(t, chain.PackageAddress("gno.land/r/exp2/relay"), counterlib.LastCaller())
	uassert.Equal(t, alice, relay.LastBumper())
}
