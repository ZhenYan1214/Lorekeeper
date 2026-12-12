package app

import (
	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/ufmt/v0"
)

// The only realm allowed to take balances over. Known at v1 deploy time
// because we own the namespace: plan the upgrade before you deploy.
const successor = "gno.land/r/buildertest/app/v2"

const admin = address("g1wymu47drhr0kuq2098m792lytgtj2nyx77yrsm") // put YOUR address here

var (
	points avl.Tree // address string -> int64
	frozen bool     // set when v2 goes live: v1 stops taking writes
)

func Earn(cur realm, n int64) {
	if frozen {
		panic("app moved to " + successor + ": call Migrate there")
	}
	if n < 1 || n > 100 {
		panic("1 to 100")
	}
	who := cur.Previous().Address().String()
	v, _ := points.Get(who).(int64)
	points.Set(who, v+n)
}

func PointsOf(addr address) int64 {
	v, _ := points.Get(addr.String()).(int64)
	return v
}

// Freeze: admin closes v1 for writes once v2 is live.
func Freeze(cur realm) {
	if cur.Previous().Address() != admin {
		panic("admin only")
	}
	frozen = true
}

// HandOver removes user's balance and returns it. Only the successor realm
// may call it; it vouches for the user (its own direct caller).
func HandOver(cur realm, user address) int64 {
	if cur.Previous().PkgPath() != successor {
		panic("only " + successor + " may take balances")
	}
	v, _ := points.Get(user.String()).(int64)
	points.Remove(user.String())
	return v
}

func Render(path string) string {
	if frozen {
		return "# App v1 (frozen)\n\nMoved to [v2](/r/buildertest/app/v2). Call `Migrate` there to bring your points."
	}
	return ufmt.Sprintf("# App v1\n\n%d users", points.Size())
}
