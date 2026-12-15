# What actually broke on Onyx

On a Gno chain every package and every failed transaction is public. So this page does not guess what goes wrong for builders: it counts. The numbers come from the public Onyx indexer at block 1,875,254 (2026-12-15). They are counts only: no builder or realm is named here. To regenerate them, run `python3 scripts/onyx-field-report.py --lint DIR` from the [Lorekeeper repository](https://github.com/ZhenYan1214/Lorekeeper/blob/main/scripts/onyx-field-report.py).

## Packages that were deployed and never went live

On Onyx a new package is stored *inert*. It goes live only when an approver checks it and enables it ([[onyx-onboarding]]). Since genesis, 1,172 addresses deployed 5,715 package paths. **240 paths, from 112 addresses, never went live.** Each one locked a storage deposit and will never run.

Type-checked again with gno v1.8.1:

- **47 do not compile** (30 addresses).
- 91 type-check clean. They are stuck for another reason, most often a dependency that was not live yet: see "The package deployed but the page says it does not exist" in [[common-errors]].
- 102 import another builder's package and were not checked.

At least 23 of the 47 break a rule of [[ai-context]]. A package can break several:

- Rule 2, a crossing call or `cur realm` written wrong: 8 packages
- Rule 3, a `runtime.*` function that does not exist: 7
- Rules 6 and 7, the old banker API: 6
- Rule 4, an old library path (`p/demo`, no `/v0`): 6
- Rule 5, `v, ok := tree.Get(k)`: 4
- Rule 10, a Go standard library that Gno does not have: 4
- Rule 1, `import "std"`: 1

The other 24 have ordinary type errors. Some of them are deliberate test packages.

`v, ok := tree.Get(k)` is the line the official gnomcp skill wrote in every failed task of the [Lorekeeper AI test](https://github.com/ZhenYan1214/Lorekeeper/tree/main/experiment). Here, the same line kept real packages off the chain.

These counts are a floor, not the size of the problem. Most compile errors are caught on the builder's machine and never reach the chain.

## Deploy transactions that failed

134 transactions failed. 44 came from one account that ran out of GNOT. The rest, with the number of senders, are:

- Out of gas: 44 from 34 senders
- The package name does not match the last path element: 15 from 10
- The path was already taken: 13 from 7
- Coins were sent with the deploy, which the inert policy refuses: 5 from 3
- The files were not sorted by name: 4 from 4
- An invalid package name, for example with a hyphen: 4 from 1
- A missing or invalid `gnomod.toml`: 3 from 3
- The namespace is not the sender's: 1

Each message and its fix is on [[common-errors]].

## Calls that failed

2,686 calls failed on 245 realms. In 742 of them the realm refused the call on purpose, for example "not the owner" or "already claimed": that is the realm working. The rest failed because of how the call was set up:

- Out of gas: 1,704 from 59 callers
- The caller could not pay the storage deposit: 82 from 36
- The realm was not live yet, shown as `unexpected node with location`: 65 from 30
- Not enough GNOT for the fee or `-send`: 50 from 6
- The wrong number of `-args`: 15 from 5
- An origin call was required, but the call came through a realm or script: 13 from 5
- A non-crossing function called with `MsgCall`: 5 from 3
- The function does not exist, shown as `name X not declared`: 4 from 3
- An `-args` value of the wrong type: 2 from 2
- Other VM errors: 4

[Hangover](https://github.com/ahmardchain/Hangover-Dev-Kit), another Gno Tavern build, counted the same kind of failures from its own window of blocks, and turns any single failed transaction into its cause and a corrected `gnokey` command. Use it for the transaction in front of you; this page is about what failed most often, and how to avoid it before you write the call.

A realm's docs page can prevent most of these. Say how much gas and storage deposit a call needs, which arguments it takes, whether it wants coins and who may call it. To start one, click **Document a realm** on the wiki's home page: the template has a table with exactly those columns. It lives at `r.<namespace>.<name>`; [[gno.land/r/nym-zhenyan030/lorekeeper]] shows a filled-in table.

## Out of gas

Running out of gas is the most common failure. To see by how much, each failure is compared with the same sender's next successful run of the same call. (The error message cannot say: the chain stops at the limit, so its "gas used" is always just over the limit.)

- Mainnet: 311 of 841 failed transactions ran out of gas. Only 29 asked for a round number: the rest sent a simulated figure as it was. Of the 292 with a later success, 58% needed less than 5% more gas and 95% less than 25% more. Their fees came to 41.8 GNOT.
- Onyx: 1,762 of 2,802 failed transactions ran out of gas, almost all with a round, hand-picked limit (1,705). The later success needed a median of 1.47 times that limit: on a testnet people guess.

Simulate first (`-simulate only`), then set `-gas-wanted` at least 5% above the simulated gas, as the official gas guide says, and more for a call whose cost depends on state that may change before it runs; a wallet or script that fills it in for you should do the same. `python3 scripts/gas-near-miss.py mainnet` reruns these numbers.

## What changed on this wiki because of it

- [[common-errors]] now has these deploy and call messages, with fixes checked against the gno v1.8.1 source.
- [[ai-context]] links here, so an agent can see which of its rules cost real builders a deploy.

Found a failure that is not here? **Edit** this page, or [[common-errors]].
