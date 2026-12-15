# Common Gno errors and fixes

Search this page for the text of your error, or paste it into the [error lookup](/r/nym-zhenyan030/lorekeeper:_errors): it returns the matching sections below. Every message here was produced by gno v1.8.1 or v1.9.0 and copied as printed. Hit a new one? **Edit** this page and add it as a `### ` heading with the exact message, and the fix that worked under it: from then on the lookup finds it.

## Compile errors (`gno lint`, `gno test`)

### `undefined: std` / `open .../gnovm/stdlibs/std: no such file or directory`

The `std` package no longer exists. Its functions moved to `chain`, `chain/runtime`, `chain/runtime/unsafe` and `chain/banker`, and `std.Address` is now the built-in type `address`. See the table in [[interrealm-cheat-sheet]].

### `open .../pkg/mod/gno.land/p/demo/avl: no such file or directory`

Old import path. Libraries moved to `gno.land/p/nt/<name>/v0`, for example `gno.land/p/nt/avl/v0`.

### `assignment mismatch: 2 variables but t.Get returns 1 value`

`avl.Tree.Get` now returns only the value (`nil` if the key is missing):

```go
v := tree.Get(key)
if v == nil {
	return // not found
}
```

Use `tree.Has(key)` if you only need to know whether the key exists.

### `undefined: crossing`

Interrealm v1 syntax. Remove the `crossing()` statement and add `cur realm` as the first parameter instead: `func Inc(cur realm) { ... }`.

### `not enough arguments in call to alpha.Inc` … `want (alpha.realm)`

`Inc` is a crossing function and you called it without the realm argument. From inside a crossing function write `alpha.Inc(cross(cur))`; in a `gnokey maketx run` script, declare `func main(cur realm)` and write the same.

### `cannot cur-call to external realm function`

You wrote `otherrealm.F(cur)`. Passing `cur` without `cross(...)` only works for functions of your own realm. Use `otherrealm.F(cross(cur))`.

### `crossing function (realm first argument) declared in non-realm package`

`cur realm` is only allowed in realms (`gno.land/r/...`). Pure packages (`gno.land/p/...`) cannot have crossing functions. Move the function to a realm, or drop the parameter.

### `cannot use cross (value of type func(rlm realm) realm) as <pkg>.realm value`

You passed `cross` itself instead of calling it. Declare the caller with a `cur realm` parameter and write `cross(cur)`. That includes a test (`func TestX(cur realm, t *testing.T)`) and a `gnokey maketx run` script (`func main(cur realm)`).

### `` `cur` is a contextual keyword: it may only be declared as the first parameter of a crossing function ``

gno v1.9.0, which Onyx runs since mid-December 2026 (v1.9.0-rc.2), reserves the name `cur`. Rename any variable or other parameter called `cur`, for example `best, cur := 0, 0`. Mainnet (v1.8.1) still accepts it, and code already on chain is not affected: this fails when you lint, test or deploy with gno 1.9.

### `invalid package name`

A package name must match `^[a-z][a-z0-9_]+$`: at least two characters, starting with a lowercase letter, so `a` or `MyPkg` fail. All `.gno` files of a package must use the same name; `_test.gno` files may also use `<name>_test`.

### `gnowork.toml file not found in current or any parent directory`

`gno test ./...` needs a workspace marker. Create an empty `gnowork.toml` at the root of your project.

## Runtime errors (tests and transactions)

### `cannot persist realm value: realm values are ephemeral and tied to a call frame`

You stored `cur`, or `cur.Previous()`, in a global variable, struct field, map or slice. Store the address instead:

```go
var lastCaller address

func Save(cur realm) {
	lastCaller = cur.Previous().Address()
}
```

### `function Page is non-crossing and cannot be called with MsgCall; query with vm/qeval or use MsgRun`

`gnokey maketx call` can only call crossing functions. To read a value, query it for free:

```bash
gnokey query vm/qeval -data 'gno.land/r/you123/app.Page("home")' -remote <rpc>
```

### `recovered: unexpected node with location gno.land/r/you123/app:0:0`

You called a realm that is not live. It is still inert, waiting for the approver, or it was refused. On Onyx, nearly every call that failed with this message was sent before the realm was enabled. Check `gnokey query vm/qpkgmeta_json -data gno.land/r/you123/app -remote <rpc>` and call again once it says `"live"`. See [[onyx-onboarding]].

### `recovered: name JoinDuel not declared`

The realm at that path has no function with that name. Check the spelling and case of `-func`, and that you are calling the version you think: `app/v2` is a different realm from `app`.

### `wrong number of arguments in call to Edit: want 4 got 3`

The count includes the hidden `cur realm` parameter, so `want 4` means three `-args` flags. Pass one `-args` per parameter, in order.

### `error parsing int "two": strconv.ParseInt: parsing "two": invalid syntax`

An `-args` value could not be converted to the parameter's type. Numbers must be plain digits, booleans `true` or `false`.

### `unexpected slice type in contract arg`

`gnokey maketx call -args` can only pass strings, numbers, booleans, addresses and `[]byte` (as base64). A function that takes `[]string`, a struct or a map cannot be called with MsgCall. Give it a crossing wrapper that takes a string, for example comma-separated values, and splits it with `strings.Split`.

### `invalid non-origin call`

The function calls `runtime.AssertOriginCall()`, so it only accepts a transaction that calls it directly: `gnokey maketx call`. Calls from another realm and from a `maketx run` script are refused. Call it with `maketx call`, from a user account.

### `insufficient account funds; 415894ugnot < 500000ugnot`

The account had less than the transaction tried to take: the left number is the balance, the right one the amount. That amount is the fee (`-gas-fee`), coins sent with `-send`, or a storage deposit. Check with `gnokey query bank/balances/<your address> -remote <rpc>`, then get GNOT from the faucet ([[onyx-onboarding]]) or lower `-gas-fee` to gas-wanted / 1000 ugnot. When the denom is a path, like `/gno.land/r/you123/app:token`, it is a coin a realm issued, and the account does not hold enough of it.

### `use NewReadonlyBanker for BankerTypeReadonly`

`banker.NewBanker` only makes bankers that can send. To read a balance, use `banker.NewReadonlyBanker().GetCoin(addr, "ugnot")`. This compiles and only fails when the code runs, so a realm without tests ships it.

### `session spend limit would be exceeded: attempted=..., used=..., limit=...`

A session key's limit counts the gas fee, the coins sent and the storage deposit, not only `-send`. Wait for the next `-spend-period`, or create a session with a higher `-spend-limit`. A session created without `-spend-limit` fails with `session has no spend limit`: it cannot even pay its fee. See [[session-keys]].

### `msg vm/exec ... not permitted by session AllowPaths [...]`

The session key signed a call outside its `-allow-paths`. `vm/exec:gno.land/r/alice/shop` allows that realm and its sub-paths only. See [[session-keys]].

### `gas used (2001101) exceeds tx's gas wanted (1000000) during operation: WriteFlat; simulate with consensus maximum ...`

`-gas-wanted` was too low. The operation name only says where the gas ran out: `WriteFlat` and `DepthSet` while saving state, `ReadFlat` while loading it, `CPUCycles` while computing. Run the same command with `-simulate only`: it sends nothing and prints `GAS USED`. Set `-gas-wanted` **at least 5% above** that, as the official gas guide says, and `-gas-fee` to at least gas-wanted / 1000 ugnot: the block can use a little more gas than the simulation did. This is the most common failure on mainnet (311 of 841), almost always a simulated figure sent with no margin, and the fee is charged anyway. Where the same call later succeeded, 58% needed less than 5% more gas and 95% less than 25% more. If a wallet or script fills in the gas for you, check that it adds a margin. The most common failure on Onyx too: see [[onyx-field-report]].

### `storage deposit processing encountered one or more errors: lockStorageDeposit failed for realm ...: unable to transfer deposit ..., insufficient coins error`

Your call made the realm store more bytes, and **the caller** pays the deposit for them: 100 ugnot per new byte. Your account did not have it after the fee. Get GNOT from the faucet, or store less per call. A realm whose calls grow its state should say how much a call costs in its docs page.

### `not enough deposit to cover the storage usage: requires 2350000ugnot for 23500 bytes`

Your `-max-deposit` is below what the call needs. Raise it, or leave it out: the default cap is the chain's `default_deposit` (100 GNOT on Onyx).

### `cannot directly modify readonly tainted object (use a method or crossing function)`

Code in one realm wrote into an object that belongs to another realm, for example a field behind a pointer it exported: `other.Config.N = 7`. Another realm's state is read-only to you; assigning its global directly does not even compile (`cannot directly mutate ...`). A copy of a value you got from another realm is read-only too: copy its fields into a new value of your own type. Call a crossing function of that realm that makes the change. See [[interrealm-cheat-sheet]].

### `caller teller is confined to the token's own realm`

A `CallerTeller` only works inside the token's own realm. A realm that moves users' tokens has them approve it, then uses `token.RealmTeller(0, cur).TransferFrom(...)`: [[tokens]].

### `ownable: caller is not owner` in a test, for the owner

The realm takes its owner from `cur.Previous().Address()` in `init`. That is the deployer on chain, but the empty address under `gno test`, so no test address matches. Write the owner as a constant. See [[testing-realms]].

### A test sees the wrong caller

There is no error message, but `cur.Previous().Address()` is not the address you set. `testing.SetRealm(...)` only affects the function that calls it. Call it directly in the test function, not in a helper:

```go
func TestEdit(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(alice)) // here, not in a helper
	app.Edit(cross(cur), "x")
}
```

## Deployment errors

### `package already exists`

Every path can be deployed once and a package cannot be updated. Deploy the new version to a new path, such as `gno.land/r/you123/app/v2`, and move state with a hand-over v1 provides: [[upgrading-realms]].

### `package name "counter" does not match path element "smokecounter"`

The package name must equal the last element of the path. A version suffix is skipped: `gno.land/r/you123/app/v2` needs `package app`. Package names allow only `a-z`, `0-9` and `_`, so a path ending in `tavern-dice` matches no name at all. Name the path `tavern_dice` or `taverndice`, with the same package name. The same rule gives `invalid package name "warmpocket-en"`.

### `mempackage "gno.land/r/you123/app" has unsorted files`

The files in an `addpkg` message must be sorted by name. `gnokey maketx addpkg -pkgdir` sorts them for you; this happens when a script or app builds the message itself. Sort the file list by name, byte order, before signing.

### `coins cannot be sent to a pure package; nothing could ever spend them`

On Onyx and mainnet the realm is stored inert and its `init()` runs in a later message, so `addpkg -send` is refused, for realms too. Deploy without `-send`, then fund it with a call once it is live. See [[coins-and-banker]].

### `1000000ugnot sent to gno.land/r/you123/app: a package submitted under the "inert" policy cannot carry a payment`

The realm version of the message above: `addpkg -send` is refused on Onyx and mainnet. Deploy without `-send`, wait until the realm is live, then send it coins.

### `invalid gnomod.toml: 'module' is required`

Every package needs a `gnomod.toml` with its path: `module = "gno.land/r/you123/app"` and `gno = "0.9"`, the same path you deploy to.

### `error parsing gnomod.toml file at "gnomod.toml": (4, 9): was expecting token =, but got keys cannot contain ( character instead`

`gnomod.toml` is TOML, not a Go `go.mod`: a `require ( ... )` block, or any line without `key = value`, fails here (the numbers are line and column). Gno needs no `require` list: imports are found from the code. Keep only `module = "gno.land/r/you123/app"` and `gno = "0.9"`, then run `gno lint .` again.

### `gnomod.toml not in mem package gno.land/r/you123/app (name=app): file does not exist`

The files you sent have no `gnomod.toml`. Put one in the package folder, as above, and deploy with `gnokey maketx addpkg -pkgdir <folder>`, which sends every file in it.

### `name must match nym-[a-z]{5,13}\d{3}`

Onyx usernames need `nym-`, 5 to 13 lowercase letters and exactly 3 digits: `nym-alice123`. See [[onyx-onboarding]].

### The package deployed but the page says it does not exist

On Onyx a new package stays **inert** until the approver bot enables it; in our deploys that took under a minute. Check with `gnokey query vm/qpkgmeta_json -data <pkgpath> -remote <rpc>`, and see why it is not live at [gpas.onyx.testnets.gno.land](https://gpas.onyx.testnets.gno.land) (mainnet: [gpas.gno.land](https://gpas.gno.land)). If you deployed a realm before the `/p/` package it imports was live, the approver cannot type-check it. Deploy the dependency and wait for `"status":"live"`. Then, as the creator, remove the stuck package with `gnokey maketx rejectpkg` and submit it again, or submit it to a new path.

### `it cannot be enabled as submitted: the chain needs ...ugnot to store its ... bytes, and its creator declared a max_deposit of ...ugnot`

The approver's status page says this when `-max-deposit` on your `addpkg` is lower than the package's storage deposit, which is charged when the package is enabled. The approver does not try the stored package again on its own: reject it with `gnokey maketx rejectpkg` and submit it again with a higher `-max-deposit`, or deploy to a new path. Size it with `-simulate only` (`STORAGE FEE`), plus room for what `init` stores.

### `g1... is not authorized to deploy packages to namespace` (it worked on gnodev)

`gnodev` does not check namespaces, so it accepts any path. On Onyx and mainnet you can only deploy under your own address, `gno.land/r/<your g1 address>/app`, or a username registered to you.

### A transaction failed and the message makes no sense

Search this page for the message first. For gas, fee and signing failures, [Hangover](https://github.com/ahmardchain/Hangover-Dev-Kit) (another Gno Tavern build) explains failed Gno transactions and keeps a [casebook of real Onyx failures](https://onyx.testnets.gno.land/r/g1ktg9s3a0ervy5aza672w6xxksscpp39mdxzgzr/casebook). If it finds a message that is not here, add it to this page.

See also: [[interrealm-cheat-sheet]] · [[onyx-onboarding]] · [[gnoweb-tags]]
