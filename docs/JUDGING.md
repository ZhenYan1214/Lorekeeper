<p align="center"><img src="assets/logo.svg" alt="" width="40" /></p>

<h1 align="center">Lorekeeper against the judging criteria</h1>

<p align="center"><a href="../README.md">README</a> &nbsp;·&nbsp; <a href="DETAILS.md">Full write-up</a> &nbsp;·&nbsp; <a href="../experiment/">Experiment</a> &nbsp;·&nbsp; <a href="https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper">Live wiki</a></p>

Gnome Tavern's four criteria, each with where to see it. Every number below can be re-run from this repository.

**The four numbers:** on the Onyx testnet, **210 deployed packages never went live**, 41 of them because they do not compile · the error lookup returns a matching fix for **all 1,023** platform failures recorded on Onyx · with Lorekeeper, AI models passed **10 of 10** hidden tests where they passed **0 of 10** alone · **59 tests**, plus 10 hidden experiment tests and 28 page examples compiled in CI.

## 1. Technical quality

| What a judge looks for | Where to see it |
|---|---|
| A real on-chain application, not a database with a chain attached | One realm serves every view through `Render()`: pages, edit forms, history, line diffs, reverts, forks, backlinks, realm docs, reviews and the AI index. No frontend, server or indexer ([architecture](DETAILS.md#architecture)) |
| Uses Gno as it is today | Interrealm v2 throughout: every transaction is a crossing function and the author is `cur.Previous().Address()`, never the origin caller. Claims are checked against `r/sys/users`, the same rule the chain uses for deployments |
| A reusable package | [`p/nym-zhenyan030/linediff`](https://onyx.testnets.gno.land/p/nym-zhenyan030/linediff): an LCS line diff in pure Gno with a colored Markdown renderer ([usage](DETAILS.md#use-the-diff-package)) |
| Gas awareness | Six design choices, each measured with `gno test` and on Onyx ([gas table](DETAILS.md#gas-and-cost)), and the gas and storage deposit of every call measured on gnodev; the worst-case diff page stays under the node's 3B query cap |
| Security | Planted-transaction defense on every line, sanitized embed API, escaped user text, anti-squatting locks, self-review refused, and a stable revision for agents that only the admin or a realm's maintainer can vouch for, so a planted edit cannot steer an agent ([threat table](DETAILS.md#security)) |
| Tests | 59 tests, including attacks, plus the 10 hidden experiment tests: `gno test ./...` ([what they cover](DETAILS.md#tests)). [CI](https://github.com/ZhenYan1214/Lorekeeper/actions/workflows/test.yml) runs them, the page rules, and every code example on the pages, on gno v1.8.1, on every push |
| What is on chain is what is here | `python3 scripts/verify-onchain.py` compares every deployed file and every seed page with the repository |

## 2. User appeal

| What a judge looks for | Where to see it |
|---|---|
| A need the core team named | [gnolang/gno#6280](https://github.com/gnolang/gno/issues/6280), the onboarding plan: Persona G builds through an AI assistant and is stopped because "assistants confuse Gno and Go". The page agents read is the answer, and it took the test from 0 of 10 to 10 of 10. The docs audit [#5462](https://github.com/gnolang/gno/issues/5462) found no CI job tests a doc code example; here CI compiles every example on every page, weekly against master too |
| Useful to someone today | Anyone asking an AI for Gno code: paste one link ([Try it in 30 seconds](../README.md#try-it-in-30-seconds)). The test shows the difference: 0 of 10 realms compiled without it, 10 of 10 passed with it |
| Nothing to install | One link in any chat, or one `gno_render` call for agents that already use the gno.land team's gnomcp |
| Easy to contribute | Edit in the browser with Adena; without a wallet, gnoweb shows the exact `gnokey` command. A reader with no time to fix a page can flag it in one click, with a reason |
| Something for every builder | Every realm gets a docs page at a predictable address, `r.<namespace>.<name>`, which its author can claim and embed in the realm itself. The template asks for what failed calls on Onyx most often got wrong: arguments, coins, who may call, gas and storage deposit |
| Help at the moment of failure | [Error lookup](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:_errors): paste a `gno` or `gnokey` error, get the fix. Run through the realm on every platform failure recorded on Onyx, it answers all 1,023 (`python3 scripts/error-coverage.py`). Out of sample, on mainnet, which no page was written from: all 384. CI reruns both every week and fails on any new error the wiki cannot answer |
| A finding nobody had counted | 35% of mainnet's failed transactions (42% on Onyx) ran out of gas by less than 5%: a simulated figure sent with no margin, from 139 addresses, 41.7 GNOT in fees. The pages now say to add 5% (`python3 scripts/gas-near-miss.py mainnet`) |
| A real problem, counted | [What actually broke on Onyx](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:onyx-field-report): every failed deploy and call on the chain, counted by [a script](../scripts/onyx-field-report.py) anyone can rerun, each linked to its fix |
| Content people need now | 30 seed pages built from the gaps in the core team's own docs audit ([gnolang/gno#5462](https://github.com/gnolang/gno/issues/5462)) and from a builder test (a token, a DAO, an NFT and a v2 upgrade written from the pages alone), each code example compiled and tested in CI ([the list](DETAILS.md#what-is-on-the-wiki)) |

## 3. Creativity

| What a judge looks for | Where to see it |
|---|---|
| A new idea, not a port | A wiki written for AI readers first: `/raw` and `_llms` turn it into a context source for coding assistants, which is where outdated Gno code comes from today |
| Uses what only a chain can do | Docs ownership follows the chain's own namespace rule; every line traces to an address and a block; other realms import the docs and show them live (`tips` changes in the same block as the edit) |
| A fresh answer to a real problem | Verification instead of AI detection: readers check or flag each revision on chain, and a flagged page is shown to agents and people until someone fixes it ([why](../README.md#what-is-new-here)) |
| Fits the organizer's vision | Gno.land's goal is "the world's open knowledge base" ([beta mainnet post](https://gno.land/r/gnoland/blog:p/beta-mainnet)); Lorekeeper complements the team's gnomcp skill instead of duplicating it |

## 4. Documentation and demo

| What a judge looks for | Where to see it |
|---|---|
| A demo anyone can try | [Live wiki on Onyx](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper) and a [two-minute walkthrough](../README.md#demo): edit, history, diff, revert, fork, check, flag, claim |
| Claims backed by evidence | [Experiment](../experiment/): two rounds, specs, hidden tests, every answer the models wrote, every compile they ran, and the grading scripts, with caveats |
| Clear README with architecture | [README](../README.md): how it works and the architecture as images, evidence table, quick start, repository map |
| Developer documentation | [Realm API](DETAILS.md#realm-api), routes, events, and two copy-paste examples for embedding pages and showing a realm's own docs ([for realm builders](DETAILS.md#for-realm-builders)) |
| Reproducible setup | [Run it yourself](../README.md#quick-start): `gno test ./...`, then `gnodev` and `scripts/seed.sh`; deploy with `scripts/deploy-onyx.sh` |
| Honest limits | [Assumptions and limitations](DETAILS.md#assumptions-and-limitations) |
