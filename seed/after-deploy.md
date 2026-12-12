# Deployed. Now what?

The checklist after `gnokey maketx addpkg` succeeds: confirm the realm is live, use it, read its state for free, watch its events, and ship fixes. Every command below is a gnokey v1.8.1 query path that works on Onyx and mainnet (checked in December 2026); the examples use this wiki's own realm.

## Checklist

1. Confirm it is live.
2. Open it in gnoweb and try every function once.
3. Read state with free queries, not transactions.
4. Check the events your functions emit.
5. Write a page about it on this wiki.

## 1. Is it live?

```bash
gnokey query vm/qpkgmeta_json -data gno.land/r/nym-zhenyan030/lorekeeper \
  -remote https://rpc.onyx.testnets.gno.land:443
```

`"status":"live"` means it is active; `"inert"` means the Onyx approver has not enabled it yet; `"absent"` means nothing is at that path. Details and what to do when it stays inert: [[onyx-onboarding]].

## 2. Open it in gnoweb

`https://onyx.testnets.gno.land/r/<you>/<name>` shows what `Render("")` returns. Add a suffix to the URL to switch tab:

| Suffix | Tab | Shows |
|---|---|---|
| none, or `:path` | Content | `Render("")`, or `Render("path")` |
| `$source` | Source | the package files |
| `$help` | Actions | every exported function, with a form and the matching `gnokey` command |
| `$help&func=Page&slug=welcome` | Actions | one function, arguments filled in |
| `$run` | Run | write a script against the realm and get its `gnokey maketx run` command |
| `$state` | State | the stored package variables, browsable |
| `$help&json` | | the function list as JSON, for scripts and AI tools |

With a wallet connected, the Actions forms sign the call for you; without one, copy the command shown under the form.

## 3. Read state without a transaction

Queries cost nothing and need no key. Set `R=https://rpc.onyx.testnets.gno.land:443` first.

```bash
# Call a function that only reads (quote string arguments)
gnokey query vm/qeval -data 'gno.land/r/nym-zhenyan030/lorekeeper.PageCount()' -remote $R
gnokey query vm/qeval -data 'gno.land/r/nym-zhenyan030/lorekeeper.Title("welcome")' -remote $R

# What gnoweb shows: path, a colon, then the Render path
gnokey query vm/qrender -data 'gno.land/r/nym-zhenyan030/lorekeeper:welcome' -remote $R

# Exported functions with their parameters, and the docs
gnokey query vm/qfuncs -data gno.land/r/nym-zhenyan030/lorekeeper -remote $R
gnokey query vm/qdoc -data gno.land/r/nym-zhenyan030/lorekeeper -remote $R

# List the files, then read one
gnokey query vm/qfile -data gno.land/r/nym-zhenyan030/lorekeeper -remote $R
gnokey query vm/qfile -data gno.land/r/nym-zhenyan030/lorekeeper/gnomod.toml -remote $R

# Bytes stored and deposit locked
gnokey query vm/qstorage -data gno.land/r/nym-zhenyan030/lorekeeper -remote $R
```

`vm/qeval` answers like `(5 int)` or `("Welcome to Lorekeeper" string)`. It can also call a crossing function (one that takes `cur realm`) declared in that realm: leave `cur` out of the expression and the node passes it. Nothing a query changes is saved, so a function that writes still needs a transaction. Full list of query paths: [interact-with-gnokey.md](https://github.com/gnolang/gno/blob/master/docs/users/interact-with-gnokey.md#querying-a-gnoland-network).

## 4. Call it

From the Actions tab, or:

```bash
gnokey maketx call -pkgpath gno.land/r/<you>/<name> -func Increment -args 1 \
  -gas-fee 1000000ugnot -gas-wanted 10000000 \
  -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 mykey
```

Add `-simulate only` to dry-run it and see the gas and storage it would use. Pass one `-args` per parameter, not counting `cur`.

## 5. Events

Emit one from a crossing function:

```go
package hello

import "chain"

func Greet(cur realm, name string) {
	chain.Emit("Greeted", "by", cur.Previous().Address().String(), "name", name)
}
```

The type comes first, then key/value pairs, all strings. Where to see them:

- In the `EVENTS:` line `gnokey maketx call` prints, next to the bank transfer and storage events.
- In the transaction result over RPC: the `tx` endpoint (by hash) or `block_results?height=...` (under `deliver_tx`, `Events`). Each Gno event carries `type`, `pkg_path` and `attrs`.
- The node has no event search or subscription: `tx_search` and `subscribe` are not available. To query history, use a [tx-indexer](https://github.com/gnolang/tx-indexer) (GraphQL): the public ones are `https://indexer.gno.land/graphql/query` (mainnet) and `https://indexer.onyx.testnets.gno.land/graphql/query` (Onyx). This wiki's field report and its approval-time counts are read from them. See [rpc-endpoints.md](https://github.com/gnolang/gno/blob/master/docs/resources/rpc-endpoints.md).

## 6. Fixing a bug

A deployed package cannot be changed or removed (only packages marked `private` can be re-uploaded). To fix one, deploy the corrected code to a new path, such as `.../myrealm/v2`, and point users to it. State does not move by itself: if the old realm has data worth keeping, it needs a function that exports it, or the new realm has to read it through the old one's public functions. Plan for that before you deploy, and run `gno test ./...` first: every mistake costs a path. More in [[testnet-to-mainnet]].

## 7. Share it

Write a page here about what you built: what it does, its path, which functions to call, and what you learned. Start from [[welcome]]. Others can then link to it, fix it, and your realm can show the page with `lorekeeper.Page("slug")`.

## 8. Get help

- [Discord](https://discord.com/invite/gnoland): community chat; ask here first when a deploy stays inert.
- [Gno Forum](https://gno.land/r/gnoland/boards2/v0): longer questions and proposals, on chain.
- [GitHub issues](https://github.com/gnolang/gno/issues): bugs in Gno itself.
- Your error message on [[common-errors]].

See also: [[onyx-onboarding]] · [[gnokey-commands]] · [[gnoweb-tags]] · [[testnet-to-mainnet]]
