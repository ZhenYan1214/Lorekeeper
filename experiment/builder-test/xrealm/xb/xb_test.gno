package xb_test

import (
	"chain"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/buildertest/xa"
	"gno.land/r/buildertest/xb"
)

func TestCrossCall(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	testing.SetRealm(testing.NewUserRealm(alice))

	uassert.Equal(t, "pong to gno.land/r/buildertest/xb", xb.CallA(cross(cur)))
	uassert.Equal(t, 1, xa.CallsFrom("gno.land/r/buildertest/xb"))

	// a user calling A directly is rejected
	uassert.AbortsContains(t, cur, "only realms", func() { xa.Ping(cross(cur), "direct") })

	xb.CallTrusted(cross(cur))
	uassert.Equal(t, 1, xa.CallsFrom("trusted"))

	// another realm is rejected
	testing.SetRealm(testing.NewCodeRealm("gno.land/r/buildertest/evil"))
	uassert.AbortsContains(t, cur, "caller is not", func() { xa.TrustedOnly(cross(cur)) })

	testing.SetRealm(testing.NewUserRealm(alice))
	uassert.Equal(t, chain.PackageAddress("gno.land/r/buildertest/xb"), xb.MyAddrAsSeenByA(cross(cur)))
}
