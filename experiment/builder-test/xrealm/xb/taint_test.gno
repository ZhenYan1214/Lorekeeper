package xb_test

import (
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/r/buildertest/xa"
	"gno.land/r/buildertest/xb"
)

func TestNoCurWrite(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(testutils.TestAddress("bob")))
	defer func() { t.Logf("recover: %v; counter=%d", recover(), xa.Counter()) }()
	xb.IncViaNoCur(cross(cur))
	t.Logf("IncViaNoCur ok, counter=%d", xa.Counter())
}

func TestSharedTree(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(testutils.TestAddress("bob")))
	defer func() { t.Logf("recover: %v; size=%d", recover(), xa.SharedSize()) }()
	xb.WriteSharedTree(cross(cur))
	t.Logf("WriteSharedTree ok, size=%d", xa.SharedSize())
}

func TestDirectNoCur(cur realm, t *testing.T) {
	defer func() { t.Logf("recover: %v", recover()) }()
	xa.IncNoCur()
	t.Logf("direct IncNoCur from test ok, counter=%d", xa.Counter())
}
