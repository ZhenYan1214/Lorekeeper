# Testing realms

How to test an interrealm v2 realm with `gno test`: where tests go, how to call crossing functions as a user, and how to check panics, coins and block height. Checked against gno v1.8.1. Official doc: [gno-testing.md](https://github.com/gnolang/gno/blob/master/docs/resources/gno-testing.md).

## Cheat sheet

| You want | Write |
|---|---|
| A test that calls crossing functions | `func TestX(cur realm, t *testing.T)` |
| The next call to come from a user | `testing.SetRealm(testing.NewUserRealm(addr))` |
| The next call to come from another realm | `testing.SetRealm(testing.NewCodeRealm("gno.land/r/you123/other"))` |
| A test address | `testutils.TestAddress("alice")` from `gno.land/p/nt/testutils/v0` |
| Coins attached to the call | `testing.SetOriginSend(chain.NewCoins(chain.NewCoin("ugnot", 1000)))` |
| Move the chain forward | `testing.SkipHeights(n)` (also adds 5 s per block to the time) |
| A panic across a realm boundary | `uassert.AbortsContains(t, cur, "text", func() { ... })` |
| A panic in the same realm | `uassert.PanicsWithMessage(t, cur, "exact text", func() { ... })` |
| Stop the test on failure | `urequire.Equal(...)` instead of `uassert.Equal(...)` |
| Act as the realm's owner | Write the owner as a constant in the realm. An owner taken from `cur.Previous()` in `init` is the empty address under `gno test` (filetests use `g1wymu47drhr0kuq2098m792lytgtj2nyx77yrsm`), so `ownable: caller is not owner` |

`uassert` and `urequire` live at `gno.land/p/nt/uassert/v0` and `gno.land/p/nt/urequire/v0`. Both also have `Equal`, `NotEqual`, `True`, `False`, `Nil`, `NotNil`, `Empty`, `NoError`, `ErrorContains`, `NotPanics`, `NotAborts`, `PanicsContains` and `AbortsWithMessage`.

## Two kinds of test files

- **In-package** (`package counter` in `counter_test.gno`): can read unexported names. A plain call such as `F(cur)` does not cross a realm boundary (`F(cross(cur))` after `testing.SetRealm` does), so use it mostly for pure helpers.
- **External** (`package counter_test`, e.g. in `counter_x_test.gno`): imports your realm by path and calls `counter.Increment(cross(cur), 1)`. Each call crosses for real, as a transaction would. Test access control here.

**`testing.SetRealm` must be called directly in the test function.** It changes the realm of the frame that calls it, so inside a helper it has no effect on your next call.

## Complete example

`counter/gnomod.toml` holds `module = "gno.land/r/you123/counter"` and `gno = "0.9"`. Put an empty `gnowork.toml` in the folder above it.

`counter/counter.gno`:

```go
package counter

import (
	"chain/runtime/unsafe"
	"strconv"
)

var (
	count int
	last  address
)

// Increment adds by (1 to 10) and records who called.
func Increment(cur realm, by int) int {
	checkStep(by)
	count += by
	last = cur.Previous().Address()
	return count
}

// Tip accepts exactly 1000ugnot sent by a user signing directly.
func Tip(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("call Tip directly from a wallet")
	}
	if unsafe.OriginSend().AmountOf("ugnot") != 1000 {
		panic("send exactly 1000ugnot")
	}
	count += 100
}

func Count() int { return count }

func LastCaller() address { return last }

func Render(path string) string {
	return "# Count: " + strconv.Itoa(count)
}

func checkStep(by int) {
	if by < 1 || by > 10 {
		panic("step must be 1 to 10")
	}
}
```

`counter/counter_test.gno` (in-package):

```go
package counter

import (
	"testing"

	"gno.land/p/nt/uassert/v0"
)

func TestCheckStep(cur realm, t *testing.T) {
	uassert.NotPanics(t, cur, func() { checkStep(10) })
	uassert.PanicsWithMessage(t, cur, "step must be 1 to 10", func() {
		checkStep(0)
	})
}
```

`counter/counter_x_test.gno` (external):

```go
package counter_test

import (
	"chain"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/p/nt/urequire/v0"
	"gno.land/r/you123/counter"
)

var (
	alice = testutils.TestAddress("alice")
	bob   = testutils.TestAddress("bob")
)

func TestIncrement(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(alice))
	urequire.Equal(t, 3, counter.Increment(cross(cur), 3))
	uassert.Equal(t, alice, counter.LastCaller())

	testing.SkipHeights(1)
	testing.SetRealm(testing.NewUserRealm(bob))
	counter.Increment(cross(cur), 1)
	uassert.Equal(t, bob, counter.LastCaller())
	uassert.Equal(t, "# Count: 4", counter.Render(""))

	uassert.AbortsContains(t, cur, "1 to 10", func() {
		counter.Increment(cross(cur), 11)
	})
}

func TestTip(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(alice))
	testing.SetOriginSend(chain.NewCoins(chain.NewCoin("ugnot", 1000)))
	before := counter.Count()
	counter.Tip(cross(cur))
	uassert.Equal(t, before+100, counter.Count())

	testing.SetOriginSend(chain.NewCoins(chain.NewCoin("ugnot", 1)))
	uassert.AbortsContains(t, cur, "exactly 1000ugnot", func() {
		counter.Tip(cross(cur))
	})

	// A realm in between: IsUserCall is false.
	testing.SetRealm(testing.NewCodeRealm("gno.land/r/you123/middle"))
	uassert.AbortsContains(t, cur, "directly from a wallet", func() {
		counter.Tip(cross(cur))
	})
}
```

`SetOriginSend` only sets what `unsafe.OriginSend()` reports; it moves no coins. Why `Tip` checks `IsUserCall()`: see [[realm-security]].

## Filetests

A filetest runs a `main` and compares its output with comments at the end. Put it in `counter/filetests/`, named `*_filetest.gno`. Give it a realm `PKGPATH` and a `main(cur realm)`:

```go
// PKGPATH: gno.land/r/you123/caller
package caller

import "gno.land/r/you123/counter"

func main(cur realm) {
	counter.Increment(cross(cur), 2)
	println(counter.Render(""))
	counter.Increment(cross(cur), 50)
}

// Output:
// # Count: 2

// Error:
// step must be 1 to 10
```

Other directives: `// SEND: 1000000ugnot` at the top; `Events:`, `Realm:`, `Gas:`, `Storage:` at the end. `gno test --update-golden-tests .` rewrites the expected blocks from the actual run.

## Running

```bash
gno test -v ./...                         # every package in the workspace
gno test -v -run TestTip ./counter        # tests whose name matches
gno test -print-runtime-metrics ./counter # cycles, allocations, storage
gno lint ./...                            # type-check, even without tests
```

With `-v`, each test also prints `--- GAS:` with the gas it used. Each test function starts from the package state left by the tests before it, so do not depend on a fresh counter (`TestTip` reads `Count()` first).

See also: [[interrealm-cheat-sheet]] · [[common-errors]] · [[realm-security]] · [[render-patterns]]
