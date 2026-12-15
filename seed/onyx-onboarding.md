# Onyx testnet onboarding

From zero to a deployed realm on `onyx-1`, the testnet the Gnome Tavern hackathon runs on. Every command below was run against Onyx in December 2026. If one no longer works, please **Edit** this page.

## Network

| | |
|---|---|
| Chain ID | `onyx-1` |
| RPC | `https://rpc.onyx.testnets.gno.land:443` |
| Web (gnoweb) | `https://onyx.testnets.gno.land` |
| Faucet | `https://faucet.gno.land` → **Onyx Faucet** |
| Node version | v1.9.0-rc.2 (mainnet runs v1.8.1) |

## 1. Create a key

```bash
gnokey add mykey
```

It asks for a password, then prints a **mnemonic** (a list of words) and your address `g1...`. Write the mnemonic down somewhere safe and never paste it anywhere: it is the only way to recover the key. `gnokey list` shows your address again.

You can also use the Adena browser wallet. To deploy with `gnokey` from the same account, import the Adena mnemonic with `gnokey add mykey -recover`.

## 2. Get test GNOT

Open the faucet, choose **Onyx Faucet**, paste your `g1...` address, pick 100, 200 or 300 GNOT, solve the captcha and press **Request drip**. Then check your balance:

```bash
gnokey query bank/balances/g1yourAddress -remote https://rpc.onyx.testnets.gno.land:443
```

The answer is in `ugnot`: 1 GNOT = 1,000,000 ugnot.

## 3. Register a username

You can only deploy under a namespace you own. Every address owns `gno.land/r/<its g1 address>/...`; a username gives a readable one, `gno.land/r/<name>/...`.

On Onyx a username must look like `nym-` + 5 to 13 lowercase letters + **exactly 3 digits**, for example `nym-alice123`. The letters after `nym-` may not start with `gno`, `gl`, `atom`, `atone`, `photon` or `cosmos`, and names on the registry's reserved list are refused too. Registration is free on Onyx.

```bash
gnokey maketx call -pkgpath gno.land/r/sys/namereg/v0 -func Register \
  -args nym-alice123 \
  -gas-fee 1000000ugnot -gas-wanted 50000000 \
  -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 mykey
```

`name must match nym-[a-z]{5,13}\d{3}` means the format is wrong, often 4 digits instead of 3. A failed call like that stops at simulation and costs nothing.

## 4. Deploy

```bash
gnokey maketx addpkg \
  -pkgpath gno.land/r/nym-alice123/hello -pkgdir ./hello \
  -gas-fee 1000000ugnot -gas-wanted 150000000 \
  -broadcast -chainid onyx-1 -remote https://rpc.onyx.testnets.gno.land:443 mykey
```

**Onyx does not activate a package immediately.** The chain runs the `inert` submission policy: your package is stored first, then an approver bot type-checks it and enables it; in our deploys that took under a minute. Check where it stands:

```bash
gnokey query vm/qpkgmeta_json -data gno.land/r/nym-alice123/hello \
  -remote https://rpc.onyx.testnets.gno.land:443
```

`"status":"live"` means it is active. `"inert"` means it is still waiting. `"absent"` means nothing is at that path.

**If it stays inert, look it up at [gpas.onyx.testnets.gno.land](https://gpas.onyx.testnets.gno.land)** (mainnet: [gpas.gno.land](https://gpas.gno.land)), the approver's own status page, by exact package path. It says `passed`, `in review queue`, or why it refused. Over 60 packages that never went live on Onyx, the reasons were: the code does not compile; `-max-deposit` is lower than the deposit the package needs (the deposit is charged when the package is enabled, so no retry with more gas helps: reject it with `gnokey maketx rejectpkg` and submit again with a higher `-max-deposit`); or the creator could not pay the deposit when the approver enabled it.

Things to know:

- **Deploy dependencies first, and wait until they are live.** The approver resolves your imports from the chain, so a realm that imports your own `/p/` package must be submitted after that package is live.
- **A path can be used once.** You cannot update a deployed package. Ship fixes to a new path such as `.../hello/v2`, and plan how data moves if it matters.
- **Run `gno test ./...` locally before deploying.** Each mistake costs you a path.

## What it costs

| | |
|---|---|
| Minimum gas price | 1 ugnot per 1,000 gas |
| Storage deposit | 100 ugnot per byte (0.1 GNOT per KB), locked against the bytes your transaction adds |
| Registering a name | 0 GNOT, plus a storage deposit (about 0.73 GNOT when we registered) |

A 60 KB realm locks at least 6 GNOT of storage deposit when you deploy it: the chain counts stored bytes, a little more than the source. `-simulate only` prints the exact `STORAGE FEE`. One faucet drip is plenty for a hackathon.

## 5. Use it

- Browse: `https://onyx.testnets.gno.land/r/nym-alice123/hello`
- Call a function in the browser: add `$help` to the realm URL. Without a wallet connected, gnoweb shows the matching `gnokey` command.
- Render from the command line: `gnokey query vm/qrender -data "gno.land/r/nym-alice123/hello:" -remote ...`
- Evaluate an expression: `gnokey query vm/qeval -data "gno.land/r/nym-alice123/hello.Count()" -remote ...`

## Local development first

`gnodev` runs a local chain and gnoweb that reload when you save:

```bash
cd hello    # the folder with gnomod.toml
gnodev .
```

Run it from the package folder: started elsewhere, it cannot find the package (`package not found`).

Open `http://127.0.0.1:8888`. Local transactions use chain ID `dev` and `-remote 127.0.0.1:26657`.

See also: [[interrealm-cheat-sheet]] · [[common-errors]] · [[gnoweb-tags]]
