# Welcome to Lorekeeper

The Gno knowledge base your AI reads before it writes code, kept right by the people who build on Gno. It is stored in a realm: anyone can edit any page from the browser, every edit is a transaction, and every page keeps its full history, a diff for each change, and one-click reverts.

## Why your AI needs it

AI models learned an older Gno. We gave two of them, Claude Sonnet and Claude Haiku, five small realms to write for v1.8.1 (a counter, a guestbook, a tip jar, a poll, a name registry) and ran hidden tests on what they wrote:

- On their own: **0 of 10** compiled. They imported the removed `std` package and library paths that do not exist on chain.
- With the official gnomcp agent skill: **5 of 10** passed. Every failure was the same one-line change, `avl.Tree.Get` now returning one value.
- With these pages: **10 of 10** passed.

The tasks, hidden tests and every file the models wrote are in the project repository, so you can run it again. Small test, honest caveats: five tasks, one run per model, and the pages were written by the same person who wrote the tasks.

## Start here

Pick the line that sounds like you:

- **I write Gno with an AI assistant.** Give it [[ai-context|Gno for AI assistants]] before it writes anything.
- **I have a hackathon and 10 minutes.** [[quick-start|Quick start]], then [[onyx-onboarding|Onyx onboarding]].
- **I know Go.** [[go-gotchas|What is different in Gno]].
- **I know Solidity.** [[solidity-to-gno|From Solidity to Gno]].
- **I found a tutorial or my AI wrote some Gno.** [[outdated-tutorials|Is it outdated?]] and the [[interrealm-cheat-sheet|interrealm v2 cheat sheet]].
- **Something fails.** Paste the error into the [error lookup](/r/nym-zhenyan030/lorekeeper:_errors), or read [[common-errors|Common errors and fixes]]. [[onyx-field-report|What actually broke on Onyx]] counts which ones hit builders most.

## Building a realm

- [[storing-data|Storing data]] · [[render-patterns|Render patterns]] · [[gnoweb-tags|gnoweb Markdown guide]]
- [[coins-and-banker|Receiving and sending GNOT]] · [[tokens|Tokens: GRC20 and GRC721]] · [[testing-realms|Testing realms]] · [[realm-security|Security checklist]]
- [[after-deploy|Deployed. Now what?]] · [[upgrading-realms|Upgrading to v2]] · [[testnet-to-mainnet|Moving to mainnet]]

## Reference

[[gnokey-commands|gnokey quick reference]] · [[session-keys|Session keys for agents]] · [[useful-packages|Useful packages]] · [[glossary|Glossary]]

## How to edit

1. Open a page and click **✏️ Edit**.
2. Change the text, write a short summary, and sign the transaction with your wallet or the `gnokey` command shown under the form.
3. Your edit appears in the page's **History** with a diff. If it was a mistake, anyone can revert it in one click.

To start a page, use **+ New page** on the home page, or write a link to it, like [[your-project]], and click it. Link pages with `[[page-name]]` or `[[page-name|text]]`.

## Building something on Gno?

Every realm and package can have a docs page here, named after its path: `gno.land/r/alice/app` is the page `r.alice.app`. Open `_new?path=gno.land/r/<namespace>/<name>` to start one, or link it from any page with `[[gno.land/r/<namespace>/<name>]]`.

- Own the namespace? **Claim** the page to become its verified maintainer.
- Show the docs inside your realm with `lorekeeper.Doc("gno.land/r/you/app")`: the community keeps them current and your realm displays the latest version.
- See [[gno.land/r/nym-zhenyan030/lorekeeper|this wiki's own docs]] and [[gno.land/r/nym-zhenyan030/tips|the tips realm]] for examples.

## Wanted: pages nobody has written yet

The official docs cover these, but no page here says what goes wrong with them yet. If you have used one, start the page: one transaction, and every agent that reads this wiki gets it.

- Calling a node from a bot or frontend: errors that come back as HTTP 200, int64 values sent as strings, `broadcast_tx_sync` accepted but not run
- Coins a realm issues itself (`banker.IssueCoin`): the denom form, the name rules, what holders cannot do
- `private = true` packages: what they cannot do
- `gnodev` beyond the basics: `-remote` to fetch packages from a chain, `-txs-file`, `-add-account`
- A frontend outside gnoweb: gno-js, gnoclient, the `gnoconnect` meta tags
- Images and links in `Render`: which hosts gnoweb shows, and the `sanitize` helpers
- Multisig accounts with `gnokey`

## Is this page still right?

Gno changes fast and AI tools still write old Gno. Under every page, readers can **✔ check** the current revision ("I verified it") or **⚠ flag** it with a reason ("this no longer compiles"). Flagged pages are listed on the home page until someone fixes them; the fix starts with a clean slate.

## Rules

- Be kind and stay on topic: Gno, gno.land and the projects built on it.
- Check facts before you write them. Link to source code or docs when you can.
- Fix mistakes instead of starting a second page about the same thing.
- Locked pages can't be edited, but anyone can **🍴 Fork** them and propose a new version.
