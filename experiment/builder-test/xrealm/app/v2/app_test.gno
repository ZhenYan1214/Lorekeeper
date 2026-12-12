package app_test

import (
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	v1 "gno.land/r/buildertest/app"
	v2 "gno.land/r/buildertest/app/v2"
)

func TestMigrate(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	admin := address("g1wymu47drhr0kuq2098m792lytgtj2nyx77yrsm")

	testing.SetRealm(testing.NewUserRealm(alice))
	v1.Earn(cross(cur), 40)
	uassert.AbortsContains(t, cur, "only gno.land/r/buildertest/app/v2", func() {
		v1.HandOver(cross(cur), alice)
	})

	testing.SetRealm(testing.NewUserRealm(admin))
	v1.Freeze(cross(cur))

	testing.SetRealm(testing.NewUserRealm(alice))
	uassert.AbortsContains(t, cur, "moved to", func() { v1.Earn(cross(cur), 1) })
	uassert.Equal(t, int64(40), v2.Migrate(cross(cur)))
	uassert.Equal(t, int64(0), v2.Migrate(cross(cur)))
	uassert.Equal(t, int64(40), v2.PointsOf(alice))
	uassert.Equal(t, int64(0), v1.PointsOf(alice))
}
