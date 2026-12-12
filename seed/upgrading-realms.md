# Upgrading a realm: from app to app/v2

On gno.land a deployed package never changes: `addpkg` to the same path fails with `package already exists`, and there is no proxy or `upgradeTo`. A new version is a new realm at a new path, usually `gno.land/r/you123/app/v2`, and **its state starts empty**. Users' balances, posts and votes stay in v1 unless v1 lets them out.

So plan the upgrade before you deploy v1. Every realm on this page compiles and passes its test on gno v1.8.1.

## The rules

- The v2 path still uses `package app`: a `/v2` suffix is skipped when the package name is checked. Give it its own folder and `gnomod.toml` with `module = "gno.land/r/you123/app/v2"`.
- v2 can import v1: `import v1 "gno.land/r/you123/app"`. It can then read v1's exported functions, and call v1's crossing functions with `v1.F(cross(cur))`.
- v2 **cannot write v1's variables**. Only v1's own crossing functions can. If v1 has no function that hands state over, the state cannot move.
- `cur.Previous().PkgPath()` tells v1 which realm is calling. You own the namespace, so you know v2's path before v2 exists: write it into v1 as a constant.
- The same goes for libraries (`/p/`): a fix is a new path, and realms that import the old one keep running the old code.

## v1: written with its successor in mind

`app/app.gno`:

```go
package app

import "gno.land/p/nt/avl/v0"

// The only realm allowed to take balances over. Deploy it later.
const successor = "gno.land/r/you123/app/v2"

const admin = address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5") // gnodev's test1 key: put YOUR address here

var (
	points avl.Tree // address string -> int64
	frozen bool     // set once v2 is live: v1 stops taking writes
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

// Freeze closes v1 for writes once v2 is live.
func Freeze(cur realm) {
	if cur.Previous().Address() != admin {
		panic("admin only")
	}
	frozen = true
}

// HandOver removes user's points and returns them. Only the successor may
// call it, and it vouches for the user: its own direct caller.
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
		return `# App v1 (frozen)

Moved to [v2](/r/you123/app/v2): call Migrate there to bring your points.`
	}
	return "# App v1"
}
```

## v2: each user moves their own state

`app/v2/app.gno`:

```go
package app

import (
	"gno.land/p/nt/avl/v0"

	v1 "gno.land/r/you123/app"
)

var points avl.Tree // address string -> int64

// Migrate moves the caller's v1 points here. Calling it twice is safe: v1
// zeroes the balance when it hands it over.
func Migrate(cur realm) int64 {
	if !cur.Previous().IsUser() {
		panic("users migrate themselves")
	}
	user := cur.Previous().Address()
	moved := v1.HandOver(cross(cur), user)
	if moved > 0 {
		v, _ := points.Get(user.String()).(int64)
		points.Set(user.String(), v+moved)
	}
	return moved
}

func PointsOf(addr address) int64 {
	v, _ := points.Get(addr.String()).(int64)
	return v
}

func Render(path string) string { return "# App v2" }
```

`app/v2/app_test.gno`:

```go
package app_test

import (
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	v1 "gno.land/r/you123/app"
	v2 "gno.land/r/you123/app/v2"
)

func TestMigrate(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	admin := address("g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5")

	testing.SetRealm(testing.NewUserRealm(alice))
	v1.Earn(cross(cur), 40)
	uassert.AbortsContains(t, cur, "only gno.land/r/you123/app/v2", func() { v1.HandOver(cross(cur), alice) })

	testing.SetRealm(testing.NewUserRealm(admin))
	v1.Freeze(cross(cur))

	testing.SetRealm(testing.NewUserRealm(alice))
	uassert.AbortsContains(t, cur, "moved to", func() { v1.Earn(cross(cur), 1) })
	uassert.Equal(t, int64(40), v2.Migrate(cross(cur)))
	uassert.Equal(t, int64(0), v2.Migrate(cross(cur)))
	uassert.Equal(t, int64(40), v2.PointsOf(alice))
}
```

## If v1 has no hand-over

Then v2 can only **read** v1. It can credit each user once with what `v1.PointsOf(user)` reports, but it must record who has claimed, and v1 keeps accepting writes nobody will count: say so on v1's page. Coins a realm holds can only leave through that realm's own code, so coins in a v1 without a withdraw function are stuck for good.

## Checklist before you deploy v1

- A successor path constant and a `HandOver`-style function for every piece of state that matters.
- An admin `Freeze` (or a pause), so v1 stops taking writes that v2 will not see.
- A withdraw path for any coins the realm holds: [[coins-and-banker]].
- A `Render` that can point users to the new version.
- Tests for the hand-over, like the one above: [[testing-realms]].

See also: [[after-deploy]] · [[realm-security]] · [[interrealm-cheat-sheet]]
