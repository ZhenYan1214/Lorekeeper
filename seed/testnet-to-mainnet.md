# Moving from testnet to mainnet

What changes when you take a realm from Onyx (`onyx-1`) to gno.land mainnet (`gnoland-1`), and a checklist for the switch. This fills the doc gap tracked in [gnolang/gno#5462](https://github.com/gnolang/gno/issues/5462). Values were read from both chains with read-only queries on 2026-12-08.

## The two networks

| | Mainnet | Onyx testnet |
|---|---|---|
| Chain ID | `gnoland-1` | `onyx-1` |
| RPC | `https://rpc.gno.land:443` | `https://rpc.onyx.testnets.gno.land:443` |
| Web (gnoweb) | `https://gno.land` | `https://onyx.testnets.gno.land` |
| Node build (from `/status`) | v1.8.1 | v1.8.1-rc.1 |
| Faucet | none | `https://faucet.gno.land` |
| Chain domain (package paths) | `gno.land` | `gno.land` |

`https://rpc.latest.testnets.gno.land:443` points at the current testnet, today Onyx. Onyx runs each mainnet release first, as its release candidate, and has mainnet's package set, so code that works on Onyx should work on mainnet. Sources: [gnoland-networks.md](https://github.com/gnolang/gno/blob/master/docs/resources/gnoland-networks.md), [rpc-endpoints.md](https://github.com/gnolang/gno/blob/master/docs/resources/rpc-endpoints.md).

Check a chain ID yourself:

```bash
curl -s https://rpc.gno.land:443/status | grep '"network"'
# "network": "gnoland-1",
```

## What is the same

These parameters were identical on both chains:

| Parameter | Value | Query |
|---|---|---|
| Gas price | 1 ugnot per 1,000 gas | `gnokey query auth/gasprice -remote <rpc>` |
| Storage price | 100 ugnot per byte | `gnokey query params/vm:p:storage_price -remote <rpc>` |
| Default deposit cap | 100,000,000 ugnot (100 GNOT) | `gnokey query params/vm:p:default_deposit -remote <rpc>` |
| Package submission policy | `inert` | `gnokey query params/vm:p:code_submission_policy -remote <rpc>` |
| Username format | `nym-` + 5 to 13 letters + 3 digits, 0 GNOT | render `gno.land/r/sys/namereg/v0` |
| CLA enforcement | disabled | render `gno.land/r/sys/cla` |
| `maketx run` (MsgRun) | only listed addresses | `gnokey query params/vm:p:run_submitters -remote <rpc>` |

The gas price moves with demand, so query it again before a big deploy. On mainnet the fee is real money and charged in full whatever gas was used, so set `-gas-fee` to gas-wanted / 1000 ugnot plus a little, not a round 1 GNOT. Package paths do not change: `gno.land/r/<namespace>/app` is written the same on both chains.

## What is different

**Real money.** Mainnet GNOT has value and there is no faucet. You need GNOT from the genesis allocation or a transfer. Every deploy locks a storage deposit: 100 ugnot per byte, on the bytes stored, which run above the source size (a 17 KB package stored 21 KB on Onyx). A 60 KB realm locks at least 6 GNOT, plus gas; `-simulate only` prints the exact `STORAGE FEE`.

**Nothing carries over.** Mainnet and Onyx are separate chains with separate state. Your Onyx username, packages, realm data and balances do not exist on mainnet. A package you deployed only on Onyx shows `"status":"absent"` in mainnet's `vm/qpkgmeta_json`. You must register your name again, deploy every package again, and re-create any data your realm needs (seed it through your realm's functions or an `init()`).

**Approvers.** Both chains store new packages as **inert** and enable them only after an approver sends `MsgEnablePackage`. The approver lists differ: `params/vm:p:pkg_approvers` returns 4 addresses on mainnet and 7 on Onyx. On Onyx most packages are enabled in the same minute. Mainnet is much slower, and what its approvers check is not documented. Counted from the mainnet indexer over the 29 hours to 2026-12-12 11:49 UTC:

- 48 `/p/` packages were submitted: 27 went live, after a median of 1 hour; 21 were still waiting, for a median of 13.6 hours so far.
- 95 realms were submitted: 15 went live, also within 2 hours; 80 were still waiting, for a median of 8 hours so far.
- About 1.4 packages were enabled per hour, one at a time.

So: deploy to mainnet days before you need it, not hours. Every package that imports another must wait for that one to go live first, so each import of your own adds a wait: copy a small helper package into the realm instead. The approver publishes each verdict at [gpas.gno.land](https://gpas.gno.land): packages that pass its automatic checks are enabled within the hour, and the rest show `in review queue`, waiting for a person; the checks themselves are not published. Watch `vm/qpkgmeta_json`: a waiting package shows `"status":"inert"` and `"reason":"waiting for a package approver to enable it"`, and gnoweb shows "Not Yet Enabled". You cannot call it or write its state until it is live. Rerun the count with `scripts/approval-times.py` in this wiki's repository.

## Switch checklist

1. **Chain ID**: `-chainid gnoland-1` instead of `onyx-1`.
2. **Remote**: `-remote https://rpc.gno.land:443` on every `gnokey` command.
3. **Funding**: check the key holds real GNOT: `gnokey query bank/balances/<g1addr> -remote https://rpc.gno.land:443`. Budget gas plus a little over 0.1 GNOT per KB of code and state, and check with `-simulate only`.
4. **Namespace**: register your username on mainnet with `gno.land/r/sys/namereg/v0` (same `Register` call as in [[onyx-onboarding]], new chain ID and remote), or deploy under your `g1...` address.
5. **Module paths**: if your namespace changed, update `module = "..."` in every `gnomod.toml` and every import of your own packages. Run `gno test ./...` and `gno lint ./...` again.
6. **Deploy order**: `/p/` packages first; wait for `"status":"live"` before deploying realms that import them.
7. **Data**: re-seed state; nothing from Onyx is copied.
8. **Links**: replace `onyx.testnets.gno.land` URLs in your Render output and README with `gno.land`.
9. **Cap the deposit**: pass `-max-deposit` so a mistake cannot lock more GNOT than you planned.

Deploy command for mainnet:

```bash
gnokey maketx addpkg \
  -pkgpath gno.land/r/nym-alice123/app -pkgdir ./app \
  -gas-fee 1000000ugnot -gas-wanted 150000000 -max-deposit 10000000ugnot \
  -broadcast -chainid gnoland-1 -remote https://rpc.gno.land:443 mykey
```

Run it with `-simulate only` first: it prints the gas used, the storage deposit (`STORAGE FEE`) and a suggested fee, and sends nothing.

## Not verified here

No transaction was sent to mainnet for this page. The approval delay on mainnet, and whether its approvers refuse some packages that Onyx accepts, are unknown. If you have deployed to mainnet, please **Edit** this page with what you saw.

See also: [[onyx-onboarding]] · [[after-deploy]] · [[gnokey-commands]] · [[coins-and-banker]]
