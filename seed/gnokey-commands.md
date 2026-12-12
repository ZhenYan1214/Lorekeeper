# gnokey quick reference

The `gnokey` commands builders use every day, with flags checked against `gnokey --help` from gno v1.8.x. In the examples, `$R` is an RPC URL, for example `R=https://rpc.onyx.testnets.gno.land:443`; chain IDs are in [[testnet-to-mainnet]].

## Keys

```bash
gnokey add mykey                 # new key; prints the mnemonic once
gnokey add mykey -recover        # import from a mnemonic (Adena, another machine)
gnokey list                      # names and g1... addresses
gnokey delete mykey
gnokey export -key mykey -output-path mykey.armor   # encrypted backup
```

Keys live in your gno home: `~/.config/gno` on Linux, `~/Library/Application Support/gno` on macOS, `%AppData%\gno` on Windows. Change it with `-home` or `GNOHOME`. `-nobackup` hides the mnemonic on screen.

## Read-only queries (free, no key)

| Query | Command |
|---|---|
| Balance | `gnokey query bank/balances/<g1addr> -remote $R` |
| Account number and sequence | `gnokey query auth/accounts/<g1addr> -remote $R` |
| Current gas price | `gnokey query auth/gasprice -remote $R` |
| Render a page | `gnokey query vm/qrender -data "gno.land/r/you123/app:path" -remote $R` |
| Evaluate an expression | `gnokey query vm/qeval -data 'gno.land/r/you123/app.Count()' -remote $R` |
| Same, JSON output | `gnokey query vm/qeval_json -data 'gno.land/r/you123/app.Count()' -remote $R` |
| List functions and params | `gnokey query vm/qfuncs -data gno.land/r/you123/app -remote $R` |
| List files / read a file | `gnokey query vm/qfile -data gno.land/r/you123/app[/file.gno] -remote $R` |
| Package docs | `gnokey query vm/qdoc -data gno.land/p/nt/avl/v0 -remote $R` |
| Packages under a prefix | `gnokey query vm/qpaths -data gno.land/r/you123 -remote $R` |
| Storage used and deposit | `gnokey query vm/qstorage -data gno.land/r/you123/app -remote $R` |
| Live / inert / absent | `gnokey query vm/qpkgmeta_json -data gno.land/r/you123/app -remote $R` |
| A chain parameter | `gnokey query params/vm:p:storage_price -remote $R` |

`vm/qrender` takes `<pkgpath>:<path>`; the part after `:` is passed to `Render`. `vm/qeval` can call exported functions of realms and `/p/` packages, but nothing it changes is saved. Quote the `-data` value in single quotes when it contains `"`.

## Transactions

Every `maketx` command ends with the key name. Common flags:

| Flag | Meaning |
|---|---|
| `-gas-wanted 10000000` | gas limit |
| `-gas-fee 1000000ugnot` | fee you pay; at least gas-wanted / 1000 ugnot at the current price. The whole fee is charged even if less gas was used, and paying more buys no priority: on mainnet, size it from `-simulate only` (the examples here round up for Onyx) |
| `-chainid onyx-1` | must match the chain (default `dev`) |
| `-remote $R` | node to use (default `127.0.0.1:26657`) |
| `-broadcast` | sign, simulate and send; `true` by default in v1.8 |
| `-simulate only` | dry run: print gas used, storage fee and a suggested fee, send nothing. Set `-gas-wanted` at least 5% above the gas used: exact figures fail in the block |
| `-simulate skip` | send without simulating first |
| `-max-deposit 5000000ugnot` | cap the storage deposit this transaction may lock |
| `-memo "text"` | free text attached to the transaction |

### Call a realm function (MsgCall)

```bash
gnokey maketx call -pkgpath gno.land/r/you123/app -func Edit \
  -args "home" -args "New text" -send 1000000ugnot \
  -gas-fee 1000000ugnot -gas-wanted 20000000 \
  -chainid onyx-1 -remote $R mykey
```

One `-args` per parameter, in order, not counting `cur realm`. `-send` attaches coins the realm can read with `unsafe.OriginSend()` (see [[coins-and-banker]]). Only crossing functions (`func F(cur realm, ...)`) can be called this way.

### Deploy a package (MsgAddPackage)

```bash
gnokey maketx addpkg -pkgpath gno.land/r/nym-alice123/app -pkgdir ./app \
  -gas-fee 1000000ugnot -gas-wanted 150000000 \
  -chainid onyx-1 -remote $R mykey
```

On Onyx and mainnet the package then waits as *inert* until an approver enables it; check with `vm/qpkgmeta_json`. The creator can remove a package that is still inert with `gnokey maketx rejectpkg`. Details in [[onyx-onboarding]].

### Run a script (MsgRun)

`script.gno`:

```go
package main

import "gno.land/r/you123/counter"

func main(cur realm) {
	counter.Increment(cross(cur), 2)
	counter.Increment(cross(cur), 3)
	println("count is now", counter.Count())
}

// Output:
// count is now 5
```

```bash
gnokey maketx run -gas-fee 1000000ugnot -gas-wanted 20000000 \
  -max-deposit 1000000ugnot \
  -chainid dev -remote 127.0.0.1:26657 mykey ./script.gno
```

`main` takes `cur realm` and crosses with `cross(cur)`, like any crossing function. `println` output is printed back to you. If the script sends coins from your account, add `-max-send <amount>ugnot`; without it such a send fails. `gnodev` accepts MsgRun from any address.

**On Onyx and mainnet, MsgRun is restricted** to the addresses in `params/vm:p:run_submitters` (one address on Onyx, three on mainnet in December 2026). Anyone else gets `<addr> is not authorized to send MsgRun`. Use `maketx run` with `gnodev`, and `maketx call` on public chains.

### Send coins (MsgSend)

```bash
gnokey maketx send -to g1destination... -send 5000000ugnot \
  -gas-fee 1000000ugnot -gas-wanted 2000000 \
  -chainid onyx-1 -remote $R mykey
```

## Sign now, broadcast later

For an offline key, or to review a transaction before sending it:

```bash
gnokey query auth/accounts/<g1addr> -remote $R         # note account_number, sequence
gnokey maketx call -pkgpath gno.land/r/you123/app -func Increment -args 1 \
  -gas-fee 1000000ugnot -gas-wanted 20000000 -broadcast=false mykey > tx.json
gnokey sign -tx-path tx.json -chainid onyx-1 -account-number 468 -account-sequence 0 mykey
gnokey broadcast -remote $R tx.json
```

`gnokey sign` writes the signature into `tx.json`. `gnokey broadcast -dry-run` checks it without sending.

See also: [[onyx-onboarding]] · [[testnet-to-mainnet]] · [[common-errors]] · [[after-deploy]]
