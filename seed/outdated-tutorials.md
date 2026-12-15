# Is this Gno tutorial outdated?

Gno changed a lot before mainnet. Blog posts (Medium, Hashnode, dev.to), videos and AI answers written before that often show code that no longer compiles. Scan the code for the signs below. Checked against gno v1.8.x, the version Onyx and mainnet run.

## Signs and fixes

| If you see | It means | Use instead |
|---|---|---|
| `import "std"`, `std.Address`, `std.Emit` | Pre-v1.8 code. The `std` package was split up. | `chain`, `chain/runtime`, `chain/runtime/unsafe`, `chain/banker`; `address` is built in. Full table: [[interrealm-cheat-sheet]] |
| `std.GetOrigCaller()`, `std.PrevRealm().Addr()` | Old caller API | `cur.Previous().Address()` |
| `crossing()` as the first statement | Interrealm v1 | `cur realm` as the first parameter |
| `cross(pkg.F)(args)` | Interrealm v1 call | `pkg.F(cross(cur), args)` |
| `gno.land/p/demo/avl`, `p/demo/ufmt`, `p/demo/uassert`... | Old library paths. On Onyx: `package "gno.land/p/demo/avl" is not available` | `gno.land/p/nt/<name>/v0` |
| `v, ok := tree.Get(k)` | Old `avl` API | `v := tree.Get(k)` (`nil` if missing), `tree.Has(k)` |
| `ownable.New()`, `ownable.NewWithOrigin()` | Old `ownable` | `ownable.NewWithAddress(addr)` |
| `grc20.NewToken("Foo", "FOO", 4)` | Old `grc20` | `token, ledger = grc20.NewToken("Foo", "FOO", 4, 0, cur)` inside `init(cur realm)` |
| `grc721.NewBasicNFT(...)`, `nft.Mint(...)` | Not in v1.8.1 | `collection, ledger = grc721.NewToken(name, symbol, 0, cur)` in `init(cur realm)`, then `ledger.Mint(to, tid)`: [[tokens]] |
| `banker.NewBanker(type)` with one argument | Old banker | `banker.NewBanker(type, cur)`; for reads `banker.NewReadonlyBanker()` |
| `std.TestSetOrigCaller` and other `std.Test...` helpers | Old test helpers | `testing.SetOriginCaller(addr)`, `testing.SetRealm(testing.NewUserRealm(addr))` |
| a `gno.mod` file | Old package config | `gnomod.toml`. `gno mod tidy` converts an old `gno.mod` |
| `gnokey maketx addpkg -deposit ...` | Removed flag: `flag provided but not defined: -deposit` | `-max-deposit` (optional cap on the storage deposit) |
| `-chainid portal-loop`, `test4`, `test5` ... `test15`, `pearl-1` | Retired testnets | `onyx-1` (testnet) or `gnoland-1` (mainnet) |
| `staging.gno.land`, chain ID `staging` | Staging has been down since July 2026 | `onyx-1`, or `gnodev` on your machine |
| `gnoland1`, betanet | Retired; `rpc.gno.land` now serves mainnet `gnoland-1` | `gnoland-1` |
| registering a name with `gno.land/r/demo/users` | That realm is gone | `gno.land/r/sys/namereg/v0` on Onyx: see [[onyx-onboarding]] |
| generics, goroutines, `fmt.Sprintf` in a realm | Go code, not Gno (common in AI answers) | see [[go-gotchas]] |

Still current, despite their age: `func Render(path string) string`, `gnokey maketx addpkg -pkgpath ... -pkgdir ...`, `gnokey maketx call -func ... -args ...`, `ufmt.Sprintf`, `panic` to abort.

The list of live networks is in [gnoland-networks.md](https://github.com/gnolang/gno/blob/master/docs/resources/gnoland-networks.md). `https://rpc.latest.testnets.gno.land:443` always points at the current testnet.

## Official examples that are behind too

Some official pages and package READMEs still show code that fails on gno v1.8.1, the version on mainnet, and on v1.9.0, which Onyx now runs (checked with `gno lint` and `gno test`, 2026-12-12):

| Where | What fails | Use instead |
|---|---|---|
| `p/nt/ownable/v0` and `authorizable` READMEs | `runtime.PreviousRealm()` from `chain/runtime`: `undefined` | `cur.Previous()`, or `unsafe.PreviousRealm()` from `chain/runtime/unsafe` |
| `p/nt/treasury/v0` README | `banker.NewBanker(banker.BankerTypeRealmSend)`: `not enough arguments` | `banker.NewBanker(banker.BankerTypeRealmSend, cur)` |
| docs: gno-testing, filetest example | `counter.Increment(cross)` | `func main(cur realm)` and `counter.Increment(cross(cur))` |
| docs: gno-packages, avl example | `var tree *avl.Tree`: nil pointer panic on first use | `var tree = avl.NewTree()` |
| docs: gno-testing | "imports resolve from your local installation" | `gno test` downloads imports from the chain: see [[testing-realms]] |
| docs: users-and-teams, explore-with-gnoweb | "username namespaces not supported" | supported since `r/sys/namereg/v0` went live: see [[onyx-onboarding]] |
| docs: getting-started | `gno fmt ./...` "rewrites" files | it only prints them; add `-w` |

## How to check quickly

1. **Lint it.** Put the code in a folder with a `gnomod.toml`, add an empty `gnowork.toml` at the root, and run:

   ```bash
   gno lint ./...
   ```

   Old code fails on the first line that uses a removed API. Look the message up in [[common-errors]].

2. **Check that an import exists on chain.** A free, read-only query:

   ```bash
   gnokey query vm/qfile -data gno.land/p/nt/avl/v0 \
     -remote https://rpc.onyx.testnets.gno.land:443
   ```

   A current path lists its files. An old one answers `package "..." is not available`.

3. **Read the source, not the blog.** The examples in [gnolang/gno/examples](https://github.com/gnolang/gno/tree/master/examples/gno.land) are tested on every change. `gnokey query vm/qfile -data gno.land/p/nt/avl/v0/tree.gno -remote ...` prints one file as deployed.

4. **Give your AI the current API.** Paste [interrealm-cheat-sheet/raw](/r/nym-zhenyan030/lorekeeper:interrealm-cheat-sheet/raw) into the chat before it writes Gno.

Found another sign? **Edit** this page and add a row.

See also: [[interrealm-cheat-sheet]] · [[common-errors]] · [[go-gotchas]] · [[onyx-onboarding]]
