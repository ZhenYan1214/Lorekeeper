package registry_test

import (
	"chain"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/exp/registry"
)

func TestRegistry(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	testing.SetRealm(testing.NewUserRealm(alice))
	registry.Register(cross(cur), "alice")
	uassert.Equal(t, alice.String(), registry.Owner("alice").String())
	uassert.AbortsContains(t, cur, "", func() { registry.Register(cross(cur), "alice") })

	// Called by another realm in a transaction alice signed: the realm owns it.
	testing.SetOriginCaller(alice)
	testing.SetRealm(testing.NewCodeRealm("gno.land/r/exp/caller"))
	registry.Register(cross(cur), "fromrealm")
	uassert.Equal(t, chain.PackageAddress("gno.land/r/exp/caller").String(), registry.Owner("fromrealm").String())
}
