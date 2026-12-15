# Gno for Go developers: the gotchas

Gno looks like Go and mostly is Go, but a few things will surprise you. This page lists what is different, with the error each one prints. Checked against gno v1.8.x; every error below was copied from `gno lint`.

| In Go you... | In Gno... |
|---|---|
| start goroutines, use channels and `select` | Not supported. Code runs in a single thread. |
| write generics, call `min`, `max`, `clear` | Not supported: Gno follows the Go 1.17 spec, before generics (`any` is allowed). |
| `import "fmt"` | Only in `_test.gno` files. Use `gno.land/p/nt/ufmt/v0` (`ufmt.Sprintf`) in realm code. |
| use `reflect`, `unsafe`, `sync`, `encoding/json`, `os` | These packages do not exist in realm code (tests get a small `os` and `fmt`). |
| call `sort.Slice` | Implement `sort.Interface` and call `sort.Sort`. |
| call `rand.Intn` | `math/rand` is Go's `math/rand/v2`: `rand.IntN`. |
| keep state in a database | Package globals of a realm *are* the database: saved after each transaction. |
| read `time.Now()` for the wall clock | You get the block time. In `gno test` it starts at 2009-02-13 23:31:30 UTC. |
| run `init()` at every program start | `init()` runs once, when the package goes live. |
| return an `error` to abort | Returning an error keeps the state changes. `panic` rolls the transaction back. |
| range over a map in random order | Maps iterate in insertion order, on every node. |
| name a package anything | The name must match `^[a-z][a-z0-9_]+$`. |
| name a variable `cur` | Fine on v1.8.1 (mainnet). gno v1.9.0, which Onyx runs, reserves `cur` for the realm parameter and refuses the package when you lint, test or deploy it: `` `cur` is a contextual keyword: it may only be declared as the first parameter of a crossing function ``. Pick another name. |
| `go get` a module | Import a package path that is deployed on chain, like `gno.land/p/nt/avl/v0`. |

Full list of supported keywords, types and stdlib packages: [go-gno-compatibility.md](https://github.com/gnolang/gno/blob/master/docs/resources/go-gno-compatibility.md).

## No concurrency

`go f()`, `make(chan int)` and `select {}` fail at lint time:

```text
goroutines are not permitted
channels are not permitted
select statements are not permitted
```

There is also no `sync` package, and no need for locks: transactions run one after another.

## The Go 1.17 spec, minus a few things

Generics fail (`name T not defined in fileset`), and so does `min(a, b)`: `built-in min requires go1.21 or later`. Dot imports fail with `dot imports not allowed in gno`. Predeclared names cannot be shadowed: `rune := rune('a')` compiles in Go but not in Gno. There are no complex numbers.

## Missing or partial stdlib

| Package | Status |
|---|---|
| `fmt` | tests only. `could not import fmt (unknown import path "fmt")` in realm code |
| `reflect`, `unsafe`, `sync`, `encoding/json` | missing: `open .../gnovm/stdlibs/reflect: no such file or directory` |
| `os`, `net/http` | missing: `could not import os (unknown import path "os")` |
| `sort` | no `sort.Slice`, `SliceStable`, `Find` |
| `errors` | `New`, `Is`, `Unwrap`, `Join`; no `As` |
| `crypto/sha256` | `Sum256` only |
| `time` | no `Sleep`, `Ticker`, `Timer`, `AfterFunc` |
| `math/rand` | v2 names only: `rand.Intn` gives `undefined: rand.Intn (but have IntN)` |

Gno adds packages Go does not have: `chain`, `chain/banker`, `chain/runtime`, `chain/runtime/unsafe` (see [[interrealm-cheat-sheet]]) and `math/overflow` for checked arithmetic. Integers wrap on overflow exactly as in Go (`int8(127) + 1` is `-128`); use `overflow.Add64p(a, b)`, which panics instead.

## Globals are state

In a realm (`gno.land/r/...`), every package-level variable is saved after each successful transaction and is there for the next one. Pointers, slices, maps and structs are saved with it: no ORM, no serialization.

```go
package counter

import "time"

var (
	count   int       // saved after every successful transaction
	created time.Time // set once, at deploy
)

func init() {
	created = time.Now() // block time when the package went live
}

func Inc(cur realm) int {
	count++
	return count
}
```

Consequences:

- `init()` (or `init(cur realm)`) runs once in the realm's lifetime, when it goes live. On Onyx and mainnet that is when the approver enables it, after your `addpkg`. Use it as a constructor. Inside it, `cur.Previous().Address()` is the deployer on chain, but the **empty address under `gno test`**: write an owner as a constant, not from `init`.
- Every byte you keep costs a storage deposit. For collections that grow, use `avl.Tree` (`gno.land/p/nt/avl/v0`) rather than a big map: a map write re-saves the whole map. See [effective-gno.md](https://github.com/gnolang/gno/blob/master/docs/resources/effective-gno.md).
- Never store `cur` or `cur.Previous()`: store the address. See [[common-errors]].

## /p/ vs /r/

| | `gno.land/p/...` (package) | `gno.land/r/...` (realm) |
|---|---|---|
| Role | library | app with state and an address |
| Globals | set by `init`, read-only afterwards | saved on chain |
| `cur realm` functions | not allowed | yes |
| Can import | `/p/` only | `/p/` and `/r/` |

## Determinism

Every validator must compute the same result, so nothing reads the outside world: no files, network, or system clock. `time.Now()` is the block time and does not move during a transaction. There is no secure randomness: anything derived from chain data can be predicted.

## Deployed code is permanent

A package path can be deployed once and never changed (unless its `gnomod.toml` says `private = true`). Ship a fix as a new path, for example `.../myapp/v2`, and plan how state moves: [[upgrading-realms]]. Test before you deploy: `gno test ./...` and `gno lint ./...`.

See also: [[interrealm-cheat-sheet]] · [[common-errors]] · [[solidity-to-gno]] · [[outdated-tutorials]]
