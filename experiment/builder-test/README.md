# Builder test: four real projects, written from the wiki alone

Run on 2026-12-12 with gno v1.8.1, before the pages went on chain.

The AI test ([round 1](../README.md), [round 2](../round2/)) used beginner realms. This one asks a harder question: when a builder makes the things hackathon builders actually make, where does the wiki run out?

## Setup

An agent (Claude) that knows Go but was told to use only the wiki's pages as its Gno reference wrote four projects:

- `token`: a GRC20 with a capped supply, owner mint, and public transfer and approve;
- `dao`: members, proposals, yes/no votes with a deadline in block height, execute when passed;
- `nft`: a GRC721 collection with a mint fee that the owner withdraws;
- `xrealm`: realm A checks which realm called it, and the move from `app` to `app/v2`.

Then it compiled and tested them with gno v1.8.1. When something failed, it read the gno source to find the right answer, and wrote down what the wiki had missed.

## Results

| Project | Result | What failed |
|---|---|---|
| `token` | passed after 1 fix | The owner, taken from the deployer in `init`, was the empty address under `gno test` |
| `dao` | passed after 1 fix | A callback writing a variable of the test package hit `cannot directly modify readonly tainted object` |
| `nft` | passed after 1 fix | `undefined: grc721.NewBasicNFT`: the wiki listed the package but not its API |
| `xrealm` | passed first try | Nothing, but the upgrade pattern had to be designed from scratch |

All four pass now: `gno test ./experiment/builder-test/...`.

## What changed on the wiki because of it

- New page **Tokens: GRC20 and GRC721**: the token, ledger and teller model, a capped token registered in `grc20reg`, an escrow realm that moves users' tokens the right way, and an NFT with a mint fee. Every realm on it compiles and passes its test.
- New page **Upgrading a realm**: how state moves from `app` to `app/v2`, with the hand-over v1 must provide, and a test.
- "The deployer" in `init` is the empty address under `gno test`: corrected on Go gotchas, From Solidity to Gno, GNOT and the banker, the AI page, Testing realms and the interrealm cheat sheet, and added to Common errors (`ownable: caller is not owner` in a test).
- Another realm's state is read-only: the realm type's full method list, and crossing callbacks, on the interrealm cheat sheet. I checked the agent's taint finding separately: writing through another realm's exported pointer panics with that message, but a closure another realm stores and runs later can still write the realm that wrote it. The pages say only what I reproduced.
- An exported function without `cur` that writes state can be called by any realm (`xrealm/xb`, `TestNoCurWrite`): now item 2 of the security checklist.
- `grc721.NewBasicNFT` added to "Is this tutorial outdated?".

## Caveats

One agent, one run, and the agent and the pages come from the same model family. The point is not a score but the list of gaps, each checked against the gno source before the pages changed.
