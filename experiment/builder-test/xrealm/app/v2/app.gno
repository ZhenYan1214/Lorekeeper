package app

import (
	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/ufmt/v0"

	v1 "gno.land/r/buildertest/app"
)

var points avl.Tree // address string -> int64

// Migrate moves the caller's v1 points here. Safe to call twice: v1 zeroes
// the balance on hand-over.
func Migrate(cur realm) int64 {
	user := cur.Previous().Address()
	if !cur.Previous().IsUser() {
		panic("users migrate themselves")
	}
	moved := v1.HandOver(cross(cur), user)
	if moved > 0 {
		v, _ := points.Get(user.String()).(int64)
		points.Set(user.String(), v+moved)
	}
	return moved
}

func Earn(cur realm, n int64) {
	if n < 1 || n > 1000 {
		panic("1 to 1000")
	}
	who := cur.Previous().Address().String()
	v, _ := points.Get(who).(int64)
	points.Set(who, v+n)
}

func PointsOf(addr address) int64 {
	v, _ := points.Get(addr.String()).(int64)
	return v
}

func Render(path string) string {
	return ufmt.Sprintf("# App v2\n\n%d users", points.Size())
}
