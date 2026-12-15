# Glossary

Short definitions of the words you meet in your first week of Gno, for gno v1.8.x. Each entry links to the wiki page that covers it, where there is one.

## Code

**Realm** — A package under `gno.land/r/...` that has state: its global variables are saved on chain after every transaction. Users and other realms call it. Start with [[quick-start]].

**Pure package** — A package under `gno.land/p/...`: reusable library code with no persistent state of its own. It cannot import realms or declare crossing functions. See [[useful-packages]].

**Ephemeral package** — The temporary package that `gnokey maketx run` creates at `gno.land/e/<your address>/run` to run your script. It is not kept. See [[gnokey-commands]].

**Render** — `func Render(path string) string` in a realm. gnoweb calls it and shows the returned Markdown; `path` is the part of the URL after the realm path and `:`. See [[render-patterns]].

**Crossing function** — A realm function whose first parameter is `cur realm`. Calling it switches the current realm to the realm that declares it. A MsgCall transaction can only call crossing functions. See [[interrealm-cheat-sheet]].

**`cur realm`** — The first parameter of a crossing function: a value describing the current realm. `cur.Previous()` tells you who called. Never store it in a variable that outlives the call. See [[interrealm-cheat-sheet]].

**`cross`** — How you call a crossing function: `other.F(cross(cur), args)` from inside a crossing function (a test's `cur` or a `maketx run` script's `main(cur realm)` included). See [[interrealm-cheat-sheet]].

**Previous realm** — `cur.Previous()`: whoever called the current crossing function, a user or another realm. Its `.Address()` is the right value for permission checks.

**Session key** — A second key allowed to sign as your account, only for the realms you list, up to a spend limit, until it expires: `gnokey maketx session create`. The realm sees your address as the caller. See [[session-keys]].

**Origin caller** — `unsafe.OriginCaller()`: the account that signed the transaction, however many realms the call went through. Do not use it for permission checks; a realm the user called can call you on their behalf. See [[realm-security]].

**avl** — `gno.land/p/nt/avl/v0`, a sorted key/value tree. Use `avl.Tree` instead of a Go `map` for data that grows, because it only loads and saves the nodes it touches. See [[storing-data]].

## Transactions and money

**MsgCall** — A transaction that calls one crossing function of a realm: `gnokey maketx call`. See [[gnokey-commands]].

**MsgRun** — A transaction that runs a `main` script you send with it: `gnokey maketx run`. On Onyx and mainnet only addresses listed in the `vm:p:run_submitters` parameter may send it. See [[gnokey-commands]].

**MsgAddPackage** — A transaction that deploys a package: `gnokey maketx addpkg`. Each path can be deployed once. See [[onyx-onboarding]].

**GNOT / ugnot** — GNOT is the native coin. Amounts on chain are in `ugnot`: 1 GNOT = 1,000,000 ugnot. See [[coins-and-banker]].

**Gas** — The unit of computation a transaction uses. You set a limit (`-gas-wanted`) and a fee (`-gas-fee`); the minimum price on Onyx and mainnet is 1 ugnot per 1,000 gas. The fee is not refunded, even if the transaction used less gas. See [[gnokey-commands]].

**Storage deposit** — GNOT locked when a transaction makes a realm's stored state bigger, 100 ugnot per byte on Onyx and mainnet. It is released when that data is deleted, to whoever sent the transaction that deleted it. See [[onyx-onboarding]].

## Accounts and names

**Address** — An account ID like `g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5`. In Gno code, `address` is a built-in type.

**Namespace** — The path segment after `/r/` or `/p/` you are allowed to deploy under: your username, or your own `g1...` address. See [[onyx-onboarding]].

**Username** — A name registered in `gno.land/r/sys/namereg/v0` that gives you a readable namespace. On Onyx and mainnet it must look like `nym-alice123` (5 to 13 letters, then 3 digits). See [[onyx-onboarding]].

**GovDAO** — The on-chain governance body of gno.land, at `gno.land/r/gov/dao`. Its proposals change chain parameters, such as the storage price, and can grant usernames outside the `nym-` format.

## Packages on chain

**Inert / live** — On Onyx and mainnet a new package is first stored *inert*: saved but not usable. It becomes *live* when an approver enables it. `gnokey query vm/qpkgmeta_json -data <path>` shows `live`, `inert` or `absent`. See [[onyx-onboarding]].

## Tools

**gno** — The language tool: `gno test`, `gno lint`, `gno fmt` (prints the result; add `-w` to rewrite the files), `gno mod init`. See [[testing-realms]].

**gnokey** — The command-line key manager and client: keys, queries, transactions. See [[gnokey-commands]].

**gnodev** — A local chain plus gnoweb that reloads your packages when you save. Every key in your keybase is funded. See [[quick-start]].

**gnoweb** — The website that shows realms, their `Render` output, source and docs, for example `https://onyx.testnets.gno.land`. See [[gnoweb-tags]].

**Adena** — A browser wallet extension for gno.land. gnoweb uses it to sign transactions from forms. See [[onyx-onboarding]].

## Networks

**Onyx** — The current testnet, chain ID `onyx-1`. It runs each mainnet release first, has a faucet, and is where the Gnome Tavern hackathon runs. See [[onyx-onboarding]].

**Mainnet (gnoland-1)** — The production chain, live since 2026-09-12. GNOT costs real money and there is no faucet. See [[testnet-to-mainnet]].

See also: [[welcome]] · [[interrealm-cheat-sheet]] · [[quick-start]] · [[gnokey-commands]]
