# Session keys: let an agent sign for you, within limits

Gno.land has session keys built into the chain. You give a second key, for example an AI agent's, the right to sign as you: only for the realms you list, up to a spend limit per period, until it expires. No realm is needed. Checked against gno v1.8.1 on a local gnodev chain.

## TL;DR

- `gnokey maketx session create` (signed by your key) registers the agent's public key under your account.
- The agent signs with its own key and adds `-master <you>`. **The realm sees you as the caller**: `cur.Previous().Address()` is your address, not the agent's.
- The chain refuses anything outside the session: another realm, a plain transfer, deploying, or more than the spend limit.
- The spend limit counts **the gas fee, the coins sent with `-send` and the storage deposit**. A session with no `-spend-limit` cannot pay its own fee, so it cannot send anything.
- `gnokey maketx session revoke` (or `revokeall`) ends it at once.

## Give an agent a session

The agent makes its own key and gives you only its public key:

```bash
gnokey add agent              # on the agent's machine
gnokey list                   # copy its pub: gpub1...
```

You create the session: here, only `gno.land/r/alice/shop`, at most 3 GNOT a day, for 7 days.

```bash
gnokey maketx session create \
  -pubkey gpub1... \
  -allow-paths vm/exec:gno.land/r/alice/shop \
  -spend-limit 3000000ugnot -spend-period 86400 \
  -expires-at 7d \
  -gas-fee 1000000ugnot -gas-wanted 10000000 \
  -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 \
  mykey
```

The agent then calls as you:

```bash
gnokey maketx call -pkgpath gno.land/r/alice/shop -func Buy -args "ale" \
  -gas-fee 1000000ugnot -gas-wanted 10000000 \
  -master g1...your-address \
  -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 \
  agent
```

## The flags

| Flag | Meaning |
|---|---|
| `-pubkey` | the agent's public key, `gpub1...` |
| `-allow-paths` | required, repeatable: `*` (anything a session may sign), `vm/exec` (any realm call), `vm/exec:gno.land/r/alice/shop` (that realm and its sub-paths `.../shop/...`, not `.../shopx`), `vm/run`, `bank/send`, `bank/multisend` |
| `-spend-limit` | the most the session may spend per period, e.g. `3000000ugnot`. Left out, it may spend nothing, not even the fee |
| `-spend-period` | seconds; `0` means the limit is for the whole session |
| `-expires-at` | required: a duration (`24h`, `7d`, `4w`), a unix time, or `none` |

## What counts against the limit

Each of these is added up per period:

- the transaction's gas fee, charged in full as always
- coins sent with `-send`
- the storage deposit the call locks

In the test, a call with a 1 GNOT fee that stored a few bytes used 1,007,900 ugnot: 1,000,000 for the fee and 7,900 for the deposit. With a 3 GNOT limit, the third such call was refused. So size the limit for fees too, and keep fees small: see the gas margin advice in [[common-errors]].

## What a session can never do

Whatever its allow-paths say, a session cannot deploy a package, create or revoke sessions, or approve and reject packages. These are refused as `cannot be signed by a session (privilege escalation)`.

## Errors

| Error | Cause |
|---|---|
| `msg vm/exec ... not permitted by session AllowPaths [...]` | the call is outside `-allow-paths` |
| `session spend limit would be exceeded: attempted=..., used=..., limit=...` | fee + send + deposit over the limit for this period |
| `session has no spend limit (attempted ...)` | the session was created without `-spend-limit` |
| `session expired: expires_at=..., block_time=...` | past `-expires-at`; create a new session |

The first three come back as `session not allowed error` and the last as `session expired error`; the line under it says which. A revoked session's key can no longer sign at all.

## Check a session

```bash
gnokey query auth/accounts/<your-address>/session/<agent-address> -remote <rpc>
```

It shows the allow-paths, the limit, `spend_used` so far and the expiry.

## Session keys or a guard realm?

A session limits what a key may sign. A realm can check things a session cannot: per-recipient allowlists, a human approval queue, rules that depend on the realm's own state. Use a session to stop an agent from touching anything else, and a realm when the rule is about the business itself. They combine: a session that may call only your guard realm.

Source: [msgs.go](https://github.com/gnolang/gno/blob/v1.8.1/tm2/pkg/sdk/auth/msgs.go), [spend.go](https://github.com/gnolang/gno/blob/v1.8.1/tm2/pkg/sdk/auth/spend.go), [allow_paths.go](https://github.com/gnolang/gno/blob/v1.8.1/gno.land/pkg/gnoland/allow_paths.go), `gnokey maketx session --help`.
