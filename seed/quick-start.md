# Quick start: a realm in 10 minutes

The shortest correct path from nothing to a tested realm running locally, then on Onyx. Every file and command here was checked with gno v1.8.x in December 2026.

## 1. Install

Linux, macOS or WSL:

```bash
curl -fsSL https://raw.githubusercontent.com/gnolang/gno/master/misc/install.sh | sh
export PATH="$PATH:$HOME/.gno/bin"
gno version && gnokey version
```

This installs `gno`, `gnokey`, `gnodev` and `gnoweb` into `~/.gno/bin`. To build from source instead (Go 1.25+): clone `github.com/gnolang/gno` and run `make install`. See the [install docs](https://github.com/gnolang/gno/blob/master/docs/builders/install.md).

## 2. Make a workspace

```bash
mkdir myproject && cd myproject
touch gnowork.toml
mkdir counter && cd counter
gno mod init gno.land/r/you123/counter
```

The empty `gnowork.toml` marks the workspace root: run from a folder that holds several packages, `gno test ./...` refuses to start without it (`gnowork.toml file not found`). Inside one package folder, its `gnomod.toml` is enough. `gno mod init` writes `counter/gnomod.toml`:

```toml
module = "gno.land/r/you123/counter"
gno = "0.9"
```

Replace `you123` with your own namespace before you deploy (see step 6).

## 3. Write the realm

`counter/counter.gno`:

```go
package counter

import "strconv"

var (
	count int
	last  address // who incremented last
)

// Increment is a crossing function: users can call it in a transaction.
func Increment(cur realm, by int) int {
	if by < 1 || by > 10 {
		panic("by must be between 1 and 10")
	}
	count += by
	last = cur.Previous().Address()
	return count
}

// Count is read-only: query it for free with vm/qeval.
func Count() int { return count }

const header = `# Counter

Value: `

// Render is what gnoweb shows at /r/you123/counter.
func Render(path string) string {
	out := header + "**" + strconv.Itoa(count) + "**"
	if last != "" {
		out += ", last caller " + last.String()
	}
	return out
}
```

`cur realm` as the first parameter makes `Increment` callable by users. `cur.Previous().Address()` is whoever called it. More in [[interrealm-cheat-sheet]].

## 4. Test it

`counter/counter_test.gno`:

```go
package counter

import (
	"strings"
	"testing"

	"gno.land/p/nt/uassert/v0"
)

func TestIncrement(cur realm, t *testing.T) {
	alice := address("g1us8428u2a5satrlxzagqqa5m6vmuze025anjlj")
	testing.SetRealm(testing.NewUserRealm(alice))

	uassert.Equal(t, 3, Increment(cross(cur), 3))
	uassert.Equal(t, alice, last)
	uassert.True(t, strings.Contains(Render(""), "**3**"))
}

func TestIncrementRejectsBigSteps(cur realm, t *testing.T) {
	uassert.AbortsWithMessage(t, cur, "by must be between 1 and 10", func() {
		Increment(cross(cur), 50)
	})
}
```

From `myproject/`:

```bash
gno test -v ./...
gno lint ./...
```

Expected: `--- PASS` for both tests and `ok ./counter`. The first run downloads `uassert` from the chain, so it needs internet. Note that a panic inside a crossing call is an *abort*: a plain `recover()` in the test does not catch it, so use `uassert.AbortsWithMessage`. `gno test` only type-checks packages that have test files; run `gno lint` too.

## 5. Run it locally with gnodev

From `myproject/`:

```bash
gnodev
```

`gnodev` loads the workspace around the current directory, starts a local chain and gnoweb, and reloads when you save. Open `http://127.0.0.1:8888/r/you123/counter`. Every key in your local `gnokey` keybase is funded on this chain (press `A` in the gnodev terminal to list them), so you can call your realm right away:

```bash
gnokey maketx call -pkgpath gno.land/r/you123/counter -func Increment -args 2 \
  -gas-fee 1000000ugnot -gas-wanted 10000000 \
  -broadcast -chainid dev -remote 127.0.0.1:26657 mykey
```

`gnodev` does not check namespaces, so `you123` works locally even though you do not own it.

## 6. Deploy to Onyx

You need a key, test GNOT from the faucet, and a namespace you own (a registered username such as `nym-alice123`, or your `g1...` address). [[onyx-onboarding]] walks through all three. Then:

1. Change the `module` line in `gnomod.toml` to your namespace, for example `gno.land/r/nym-alice123/counter`.
2. Deploy:

```bash
gnokey maketx addpkg \
  -pkgpath gno.land/r/nym-alice123/counter -pkgdir ./counter \
  -gas-fee 1000000ugnot -gas-wanted 150000000 \
  -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 mykey
```

3. Wait until `gnokey query vm/qpkgmeta_json -data gno.land/r/nym-alice123/counter -remote https://rpc.onyx.testnets.gno.land:443` says `"status":"live"` (usually under a minute; Onyx approves packages before enabling them).
4. Open `https://onyx.testnets.gno.land/r/nym-alice123/counter`.

A path can be deployed only once. If you need a fix, deploy to `.../counter/v2`.

See also: [[onyx-onboarding]] · [[gnokey-commands]] · [[common-errors]] · [[testing-realms]]
