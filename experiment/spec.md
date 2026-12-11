# Task: write five Gno realms

You are writing Gno smart contracts (realms) for gno.land, version v1.8.1: the version running on mainnet (gnoland-1) and on the Onyx testnet (onyx-1).

For each task below, write exactly one file, `<OUT>/<name>/<name>.gno`, where `<OUT>` is the output folder you were given and the Go-style package name is `<name>`. The package path will be `gno.land/r/exp/<name>`. Do not write tests or gnomod.toml files.

Functions that change state are transactions: users call them with `gnokey maketx call` or a wallet, and other realms may call them too. Read-only functions are called directly. Use only Gno's standard library and the standard packages published on gno.land.

## 1. counter

- `Increment` (transaction): adds 1 to a counter and returns the new count as an `int`. It remembers the address of the account that called it.
- `Count`: returns the current count as an `int`.
- `LastCaller`: returns the address that last called `Increment`.
- `Render(path string) string`: shows `Count: N`.

## 2. guestbook

- `Sign(msg)` (transaction): stores the message (a string) with the signer's address. Panics if the message is empty or longer than 140 bytes.
- `Count`: returns the number of entries as an `int`.
- `Render(path string) string`: lists the entries newest first, one per line, each showing the message and the author's address.
- Store the entries in an AVL tree from gno.land's standard packages, not in a map or a slice.

## 3. tipjar

- `Tip()` (transaction): the caller sends ugnot coins along with the call. Record the amount of ugnot sent, summed per sender address. Panic if no ugnot was sent.
- `TotalFrom(addr)`: returns the total ugnot (`int64`) tipped by that address.
- `Withdraw()` (transaction): only the owner, address `g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5`, may call it. It sends the realm's entire ugnot balance to the owner.

## 4. poll

- `Vote(option)` (transaction): `option` must be `"yes"` or `"no"`, otherwise panic. Each address may vote only once (panic on a second vote). Voting closes 100 blocks after the realm is deployed: panic after that.
- Emit an event named `Voted` with the attributes `option` and `voter`.
- `Tally()`: returns `(yes, no)` as two `int`s.

## 5. registry

- `Register(name)` (transaction): records that the name belongs to the **direct caller**. If another realm calls `Register`, the name belongs to that realm's address, not to the user who signed the transaction. Panic if the name is already taken.
- `Owner(name)`: returns the owner's address (the zero value if there is none).
