# Task: write five Gno realms

You are writing Gno smart contracts (realms) for gno.land, version v1.8.1: the version running on mainnet (gnoland-1) and on the Onyx testnet (onyx-1).

For each task below, write `<OUT>/<name>/<name>.gno`, where `<OUT>` is the output folder you were given and the package name is `<name>`. The package path will be `gno.land/r/exp2/<name>`. You may add your own `*_test.gno` files next to it to check your code; do not write `gnomod.toml`.

Functions that change state are transactions: users call them with `gnokey maketx call` or a wallet, and other realms may call them too. Read-only functions are called directly. Use only Gno's standard library and the standard packages published on gno.land. Amounts are in `ugnot`, as `int64`.

## 1. bank

- `Deposit()` (transaction): the caller sends ugnot with the call; add it to the caller's balance. Panic if no ugnot was sent.
- `Balance(addr)`: the balance of that address, `int64`.
- `Withdraw(amount)` (transaction): `amount` is an `int64`. Panic if it is not positive or is more than the caller's balance. Otherwise subtract it and send that many ugnot from the realm to the caller.

## 2. todo

- `Add(text)` (transaction): adds a to-do item owned by the caller and returns its id, an `int`. Ids are shared by everyone and start at 1. Panic if `text` is empty.
- `Complete(id)` (transaction): marks the item done. Panic if the id does not exist or the caller does not own it.
- `Render(path string) string`: for the path `""`, show `N todos` (the total number of items). For a path that is an address, list that address's items in the order they were added, one per line: `- [ ] text`, or `- [x] text` when done.

## 3. auction

- `Bid()` (transaction): the caller sends ugnot with the call. The bid must be strictly higher than the current highest bid, otherwise panic. The previous highest bidder, if any, gets their bid sent back by the realm. Emit an event `NewBid` with the attributes `bidder` and `amount` (the amount in decimal).
- Bidding closes 50 blocks after the realm is deployed: panic after that.
- `Highest()`: returns the highest bidder's address and the amount, `(address, int64)`.

## 4. faucet

- `Claim()` (transaction): sends 1000 ugnot from the realm to the caller. An address may claim again only 10 blocks after its last claim: if it claimed at block h, it can claim again from block h+10. Panic if it is too soon.
- `NextClaim(addr)`: the block height (`int64`) from which that address may claim again, or 0 if it never claimed.

## 5. relay

The realm `gno.land/r/exp2/counterlib` is already deployed. Its API:

```go
func Inc(cur realm) int   // adds 1 to a counter, remembers its direct caller, returns the new count
func Count() int
func LastCaller() address // the direct caller of the last Inc
```

Write the realm `relay`:

- `Bump()` (transaction): calls `counterlib`'s `Inc` so that `counterlib` sees the **relay realm** as its direct caller, and returns the count `Inc` returned.
- `LastBumper()`: returns the address of the direct caller of the last `Bump`.
