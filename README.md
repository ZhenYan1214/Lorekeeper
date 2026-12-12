<p align="center">
  <img src="docs/assets/banner.png" alt="Lorekeeper: make your AI write Gno that compiles" width="100%" />
</p>

<h3 align="center">The knowledge base your AI reads before it writes Gno.<br />A wiki stored in a Gno realm, kept right by the builders who hit the errors.</h3>

<p align="center">
  <a href="https://github.com/ZhenYan1214/Lorekeeper/actions/workflows/test.yml"><img src="https://github.com/ZhenYan1214/Lorekeeper/actions/workflows/test.yml/badge.svg" alt="CI: realm tests and every wiki code example, on gno v1.8.1" /></a>
  <img src="https://img.shields.io/badge/gno-v1.8.1-e2b863?style=flat-square&labelColor=1f2124" alt="gno v1.8.1" />
  <img src="https://img.shields.io/badge/Onyx-210_packages_never_went_live-e2b863?style=flat-square&labelColor=1f2124" alt="On Onyx, 210 deployed packages never went live" />
  <img src="https://img.shields.io/badge/AI_test-10%2F10_with,_0%2F10_without-a8dcc0?style=flat-square&labelColor=1f2124" alt="AI test: 10 of 10 with Lorekeeper, 0 of 10 without" />
  <img src="https://img.shields.io/badge/tests-59_%2B_10_hidden-a8dcc0?style=flat-square&labelColor=1f2124" alt="59 tests plus 10 hidden experiment tests" />
</p>

<p align="center">
  <a href="https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper"><b>Live wiki</b></a> &nbsp;·&nbsp;
  <a href="#try-it-in-30-seconds"><b>Try it in 30 seconds</b></a> &nbsp;·&nbsp;
  <a href="https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:onyx-field-report"><b>What broke on Onyx</b></a> &nbsp;·&nbsp;
  <a href="docs/DETAILS.md">Full write-up</a> &nbsp;·&nbsp;
  <a href="experiment/">Experiment data</a>
</p>

<p align="center"><sub>Gnome Tavern hackathon · deployed on the Onyx testnet · every code sample on the wiki compiled and tested with gno v1.8.1</sub></p>

<br />

## The problem, counted on chain

On the Onyx testnet, 985 addresses deployed packages, and **210 of those packages never went live**. 41 do not compile, and at least 19 of those break a rule that one page could have told their authors, `v, ok := tree.Get(k)` among them. Another **794 calls failed on setup**: too little gas, no storage deposit, the wrong arguments, or a realm called before it was live. The largest single cause on both chains is a simulated gas figure sent with no margin: **42% of Onyx's failed transactions and 35% of mainnet's** were short of gas by less than 5%, and on mainnet those fees came to 41.7 GNOT ([`scripts/gas-near-miss.py`](scripts/gas-near-miss.py)). Every count comes from the public indexer, by [a script you can rerun](scripts/onyx-field-report.py), and [the field report](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:onyx-field-report) links each failure to its fix.

**Paste the error, get the fix.** The wiki's [error lookup](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:_errors) takes a `gno` or `gnokey` error as it was printed and returns the fix other builders wrote down, from the reviewed revision first. I ran it, in the realm, on every platform failure recorded on Onyx so far: **all 1,023 failed deploys and calls (53 distinct messages) get a matching fix**. The first run answered 89%; the six messages it missed are now on the page. That is in-sample, since the page was written from them, so I also ran it on mainnet, which no page was written from: **all 384 platform failures there (33 distinct messages) get the right fix too**. A day later Onyx had 1,094 (54 distinct), and the new ones were all answered as well. `python3 scripts/error-coverage.py` reruns it against the live indexer.

AI models make the same mistakes, because they learned an older Gno: in my test, Claude Sonnet and Haiku passed **0 of 10** hidden tests on their own. Gno changes faster than any model is retrained, so the fix has to live somewhere that changes as fast as the chain, and that anyone who hits the error can correct. Lorekeeper is that place: a wiki stored in a Gno realm, written for people and for their agents.

The gno.land core team names this builder in its onboarding plan ([gnolang/gno#6280](https://github.com/gnolang/gno/issues/6280)): Persona G, who builds through an AI assistant, needs "the assistant gets Gno right", and is stopped because "assistants confuse Gno and Go". The same table lists what stops three more: guesswork about gas (Persona A: every call on this wiki is measured), no migration guide (Persona B: [From Solidity to Gno](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:solidity-to-gno)) and no starter templates (Persona C: a quick start, a token, an escrow, an NFT and an upgrade, each compiled). And the core team's docs audit ([#5462](https://github.com/gnolang/gno/issues/5462)) found that no CI job tests a doc code example; here every example on every page is compiled and tested in CI, and once a week against gno's master branch, so a page is fixed before a release breaks it.

<p align="center"><img src="docs/assets/how-it-works.png" alt="A builder hits an error, fixes the page in one transaction (Edit, Check, Flag or Claim), and every AI assistant reads the fix through ai-context/stable/raw or _llms" width="100%" /></p>

## Try it in 30 seconds

Paste this into your AI assistant before you ask for Gno code:

```text
Before writing any Gno, read https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context/stable/raw and use it as your reference.
```

The `stable` address serves only the latest revision that the wiki's maintainer wrote or checked and nobody flagged, so a stranger's edit from a block ago cannot steer your agent. I tested it with Claude Sonnet and Haiku; the page is plain Markdown, so any assistant that can open a URL can read it.

Using [gnomcp](https://mcp.gno.dev), the gno.land team's MCP server? There is nothing to install: tell your agent to `gno_render` `gno.land/r/nym-zhenyan030/lorekeeper:_llms`. When its code fails, it can `gno_render` `gno.land/r/nym-zhenyan030/lorekeeper:_errors?q=<the error>` before guessing. When a page's code fails, the agent can report it with `gno_call` `Flag(slug, reason)`, once you agree, so the next agent is warned.

## What is new here

The gno.land team already ships the best Gno reference for agents, the [gnomcp skill](https://github.com/gnoverse/gno-mcp/tree/main/skills/gno). Its own docs say it is hand-distilled and "can drift as the language evolves", and by design it covers the language and the system realms. Lorekeeper adds the two layers a core team cannot write alone, on chain:

| Someone does this | What everyone else gets |
|---|---|
| A builder hits an error and **fixes the page** in the browser | One transaction later, every AI that reads the page gets the fix. The old text stays in the history, one click from a revert |
| A reader finds a mistake but has no time to fix it, and **⚠ flags** it with a reason | The page is marked in `_llms` and pinned to the top of the home page until someone fixes it. A wrong answer stops spreading |
| A builder hits an error nobody wrote down and **adds it** to Common errors as a heading with the fix | The next person or agent who pastes that error into the lookup gets the fix |
| A reader verifies a page and **✔ checks** it | Agents see which revision was verified, by whom. The next edit starts with a clean slate |
| A realm author **claims** `r.alice.app`, the docs page of `gno.land/r/alice/app` | Anyone can still improve it, but only the owner of the `alice` namespace can lock it. An agent asked to call the realm reads it before guessing from the source |

Gno.land's own goal is to become "the world's open knowledge base" ([beta mainnet post](https://gno.land/r/gnoland/blog:p/beta-mainnet)). Lorekeeper is a small, working piece of that: knowledge with an owner, a history and a review on every line, readable by people and by their agents.

<details>
<summary><b>Design questions</b>: why on chain, why reviews instead of AI detection, why not only send fixes upstream, can someone deface a page</summary>

- **Why store a wiki on chain?** Attribution and history come for free and cannot be rewritten: every line traces to an address and a block. Docs ownership can follow the chain's own namespace rule. And other realms can import the docs: `lorekeeper.Section(...)` shows the latest text inside any realm, updated in the same block as the edit.
- **Why reviews, not AI detection?** Telling AI text from human text does not work. The gno.land team paused its own bounty program because "a large portion of entries are clearly AI-generated", and inaccurate. Asking "is this revision right?" and keeping the answers on chain does work.
- **Why not only send fixes upstream?** We do: writing the pages turned up problems in the official docs (the filetest example in `gno-testing.md` does not compile, and `gno-security-guide.md` checks `!cur.IsCurrent()`, which `gno-interrealm-v2.md` says is always true), and the `tree.Get` gap is filed as [gnoverse/gno-mcp#126](https://github.com/gnoverse/gno-mcp/issues/126), with a controlled test: the skill as it is, 7 of 12 realms wrote the broken line; with a two-part patch, 0 of 12 ([experiment/get-fix](experiment/get-fix/)). The fix for it is [gnoverse/gno-mcp#127](https://github.com/gnoverse/gno-mcp/pull/127). Reading every official page and example README against v1.8.1 turned up more examples that fail today (listed in [outdated-tutorials](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:outdated-tutorials)); the four package READMEs that no open PR touches are fixed in [gnolang/gno#6615](https://github.com/gnolang/gno/pull/6615), and the gas near-miss counts went to [gnolang/gno#6276](https://github.com/gnolang/gno/issues/6276), the open issue on gas estimation. If gnomcp fixes #126, the official skill and this wiki may tie on these tasks; that is the point. The wiki is where such a line is found and measured, and fixed for agents in the meantime: an upstream fix waits for a release; a wiki page changes in one block.
- **Can someone deface a page?** They can edit it, as on any wiki. Every revision is kept, anyone can revert, and pages can be locked. See [who can do what](#how-it-works) and the [threat table](docs/DETAILS.md#security).

</details>

## Evidence you can re-run

| Question | Answer | Check it |
|---|---|---|
| Is this a real problem, outside my test? | On the Onyx testnet, **210 deployed packages never went live**; 41 of them do not compile, at least 19 of those break a rule on the AI page, `v, ok := tree.Get(k)` included. 794 calls failed on setup: gas, storage deposit, arguments, a realm not live yet | `python3 scripts/onyx-field-report.py` · [the report](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:onyx-field-report) |
| Does it help models write Gno that works? | Claude Sonnet and Haiku, five realms each, hidden tests, no compiler: **0 of 10 alone, 5 of 10 with the official skill, 10 of 10 with Lorekeeper**. All five failures with the skill were one line, now reported upstream ([#126](https://github.com/gnoverse/gno-mcp/issues/126)) | [experiment/](experiment/) · `bash experiment/run.sh experiment/results/C-sonnet` |
| Was the page written to fit the test? | Round 2 used five new tasks with the page frozen beforehand: **10 of 10** without a compiler, where the official skill got 8 of 10 and nothing got 0; with a compiler, every task right on the first compile | [round 2](experiment/round2/) |
| Does it cover what builders actually build? | An agent wrote a capped GRC20, a DAO, an NFT with a mint fee and an `app` → `app/v2` upgrade from the pages alone: one passed first try, three after one fix each. The three gaps it hit are now two new pages and six corrections | [builder test](experiment/builder-test/) |
| Doesn't a compiler make it unnecessary? | With a compiler the official skill reaches 10 of 10 too, after **17 compiles; the 6 KB page needed 10**. With nothing, 3 of 10 after 25 | [round 2 logs](experiment/round2/) |
| Does the error lookup answer real failures? | All **1,023** platform failures on Onyx so far (53 distinct messages: gas, funds, deposit, arguments, paths) return a matching fix, run through the realm itself. Out of sample, on mainnet, whose failures no page was written from: all **384** (33 distinct). CI reruns both weekly and fails on any new error the wiki cannot answer | `python3 scripts/error-coverage.py --top` · `... mainnet --top` |
| What fails most on the real chain? | A gas figure with no margin: on mainnet, 290 of 830 failed transactions (35%), from 139 addresses, were short by less than 5%, 274 by less than 0.1%, even plain GNOT transfers. The wiki now says to add 5%, as the official gas guide does | `python3 scripts/gas-near-miss.py mainnet` |
| Are the wiki's own code samples right? | All **28 complete examples** on 15 pages compile and pass their tests on gno v1.8.1, in [CI on every push](https://github.com/ZhenYan1214/Lorekeeper/actions/workflows/test.yml). Before deploying, about 580 statements on the pages were checked one by one against the v1.8.1 source and the live chains: 12 were wrong (among them "don't iterate maps" and when `init` runs on Onyx) and 13 imprecise. All are fixed | `python3 scripts/check-code.py` · [Gno for AI assistants](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context) |
| Is the realm itself solid? | **59 tests**, among them planted transactions, a planted edit checked by a second address, lock squatting and render-cost attacks; a one-line edit to a 14 KB page costs **~1.9M gas** for the diff | `gno test ./...` · [tests](docs/DETAILS.md#tests) · [gas](docs/DETAILS.md#gas-and-cost) |
| Is what runs on chain this code? | Every deployed file and every seed page compared with this repository | `python3 scripts/verify-onchain.py` |

<p align="center"><img src="docs/assets/results.png" alt="Round 1, no compiler: on their own 0 of 10 realms passed, with the official gnomcp skill 5 of 10, with Lorekeeper 10 of 10" width="100%" /></p>

<p align="center"><img src="docs/assets/round2.png" alt="Round 2, with a compiler: nothing 3 of 10 after 25 compiles; official skill 10 of 10 after 17 compiles; the Lorekeeper AI page 10 of 10 after 10 compiles, every task right on the first compile" width="100%" /></p>

A small test, with honest caveats: one run per model and condition, and the same person wrote the tasks and the page. Both are [listed in full](experiment/), along with every file the models wrote.

### Check every claim in 10 minutes

1. **Is the problem real?** `python3 scripts/onyx-field-report.py` (no install, about a minute) reads the public Onyx indexer and prints what failed on the chain. Add `--lint DIR` to type-check every package that never went live with your own gno.
2. **Does the page work?** Paste the line from [Try it in 30 seconds](#try-it-in-30-seconds) into any AI and ask for a tip jar realm. Compare with the same request without the line.
3. **Is the deployed code this code?** `python3 scripts/verify-onchain.py` compares every file on chain and every seed page with this repository.
4. **Do the experiments hold?** `bash experiment/round2/run.sh experiment/round2/results/with-compiler/C-sonnet` reruns the hidden tests on the saved answers (needs gno v1.8.1).
5. **Does the wiki work?** Follow [Try the wiki in two minutes](#demo): edit, see the diff, revert, check or flag.

## The lines models actually wrote

These are from the test, and all of them fail on today's chain:

| What the model wrote | What happened | Where Lorekeeper fixes it |
|---|---|---|
| `import "std"` | `no such file or directory`. Haiku read it as a broken install and gave up, even with a compiler | [Common errors](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:common-errors) lists this exact message |
| `gno.land/p/demo/avl` | Not on chain: libraries now live under `p/nt/.../v0` | [AI page](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context), rule 4 |
| `runtime.PreviousRealm()` | Does not exist: the caller is `cur.Previous().Address()`. The official `p/nt/ownable/v0` README shows the same line, so a model that copies the official example writes it too | [AI page](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context), rule 3 |
| `v, ok := tree.Get(k)` | Does not compile: `Get` returns one value. **All five failures with the official skill** | [AI page](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context), rule 5, and [the `avl` page](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:p.nt.avl.v0) |

In [the field report](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:onyx-field-report), three builders on Onyx lost packages to the exact `tree.Get` line the official skill wrote in my test. Every message from the chain is now on [Common errors](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:common-errors) with its fix.

## How it works

<p align="center"><img src="docs/assets/architecture.png" alt="Architecture: people and AI assistants read and sign; one realm in seven files stores append-only revisions; it imports linediff and checks namespaces in r/sys/users; any other realm can embed its pages" width="100%" /></p>

<details>
<summary><b>Who can do what</b>, and what stops abuse</summary>

| Who | Can | Cannot |
|---|---|---|
| **Anyone with a wallet** | Create, edit, revert and fork pages; start a docs page for any realm | Edit a locked page; make more than 20 edits or reviews per 100 blocks |
| **A reader** | ✔ Check or ⚠ flag the current revision, with a note or a required reason | Review a revision they wrote |
| **A page's creator** | Lock or unlock their page (locked pages stay forkable) | Lock it again once the admin has unlocked it; gain any rights over a realm's docs page by writing it first |
| **A namespace owner** | Claim the docs pages of realms in their namespace, then lock them | Claim a namespace that is not theirs: checked against `r/sys/users` |
| **The admin** (the deployer) | Lock or unlock any page; hand the role over with `SetAdmin` | Delete history: there is no delete |
| **Another realm** | Read pages, sections, realm docs and review status, sanitized | Receive a form planted in page text: every `<gno-form>` is neutralized, code blocks included |
| **An AI agent** | Read any page as `/stable/raw`, the latest revision the maintainer wrote or checked with no flags; see every page's review status in `_llms`; flag a page whose code failed | Be steered by a stranger's fresh edit: a revision checked only by other addresses never becomes stable |

</details>

## Demo

| | |
|---|---|
| Live wiki | **[onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper)** · Onyx testnet (`onyx-1`), no wallet needed to read |
| The page for AI assistants | **[Gno for AI assistants](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context)** · thirteen rules, each linked to its line in the gno source, and one realm that uses them all |
| Embed demo | [`r/nym-zhenyan030/tips`](https://onyx.testnets.gno.land/r/nym-zhenyan030/tips) · "Gno tip of the block": stores no text, reads each tip live from a wiki section, warns when it is flagged, and shows its own docs at [`:about`](https://onyx.testnets.gno.land/r/nym-zhenyan030/tips:about) |
| Line-diff package | [`p/nym-zhenyan030/linediff`](https://onyx.testnets.gno.land/p/nym-zhenyan030/linediff) · LCS line diff with a colored Markdown renderer, usable by any realm |
| 30 seed pages | For AI assistants, newcomers, error messages, tokens, upgrades, building blocks, shipping, and the packages everyone imports: [the full list](docs/DETAILS.md#what-is-on-the-wiki) |

**Try the wiki in two minutes:**

1. Open [a page](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:welcome) and click **✏️ Edit**. The form is prefilled with the current text.
2. Change something, add a summary, and submit. Sign with Adena, or run the `gnokey` command gnoweb shows under the form.
3. Open **History**: your edit is a new revision with a colored line diff. Click **revert to this** on any older row to undo it.
4. Write `[[any-name]]` in a page: it becomes a link, a ✚ if the page does not exist yet, and the target lists your page under **Linked from**.
5. Click **🍴 Fork** to copy a page to a new name you own, then **Compare with the original**.
6. Under a page you did not write, click **✔ I checked it** or **⚠ It's outdated or wrong**. A flag needs a reason; it shows on the page and on the home page until the next edit.
7. Click **Document a realm** on the home page and enter your realm's path. Then click **Claim these docs**: if you own the namespace, you are now its maintainer.

## Quick start

Requires gno, gnodev and gnokey v1.8.1.

```bash
gno test ./...                                    # 59 tests + the experiments' 10
gnodev local -paths gno.land/r/nym-zhenyan030/lorekeeper,gno.land/r/nym-zhenyan030/tips
python3 scripts/check-code.py                     # compile and test every code example on the pages
bash scripts/seed.sh local                        # write the 30 seed pages to the local chain
```

To deploy under your own namespace, change `NS` in `scripts/deploy-onyx.sh` and the module paths, then run it. For mainnet, `bash scripts/deploy-mainnet.sh <key>` builds a copy for your address (`scripts/build-mainnet.py`), runs every test on it, and deploys after you confirm. Mainnet approvals take hours (`scripts/approval-times.py`), so the script never waits on one: run it again to see what is live. Afterwards, `python3 scripts/verify-onchain.py` (or `... local`) checks that every package file on chain is byte-identical to the repository, and that every seed page's current text equals its file in `seed/`. More in [run and deploy](docs/DETAILS.md#run-and-deploy).

> **Building a realm?** Show living docs inside it. `lorekeeper.Section("onyx-onboarding", "Network")` returns the latest text of one section, sanitized and safe to return from your `Render`; `lorekeeper.Doc("gno.land/r/you/app")` returns your realm's own docs page, and `lorekeeper.Status(...)` tells you if readers flagged it. Copy-paste examples and the full API: [for realm builders](docs/DETAILS.md#for-realm-builders).

## Repository

| Path | What it is |
|---|---|
| [`r/lorekeeper`](r/lorekeeper) | The wiki realm: [`wiki.gno`](r/lorekeeper/wiki.gno) state and read API, [`render.gno`](r/lorekeeper/render.gno) every view, [`errors.gno`](r/lorekeeper/errors.gno) the error lookup, [`pkgdocs.gno`](r/lorekeeper/pkgdocs.gno) realm docs and `Claim`, [`reviews.gno`](r/lorekeeper/reviews.gno) `Check` and `Flag`, [`links.gno`](r/lorekeeper/links.gno) wiki links and backlinks, [`markdown.gno`](r/lorekeeper/markdown.gno) the sanitizer |
| [`p/linediff`](p/linediff) | Line diff: LCS, unified hunks, Markdown, `ChangeStats` |
| [`r/tips`](r/tips) | Embed demo: "Gno tip of the block", read live from the wiki |
| [`seed`](seed) | The 30 seed pages (23 guides, 7 package and realm docs), as Markdown |
| [`experiment`](experiment) | The AI test, both rounds: specs, hidden tests, every answer, every compile, grading scripts |
| [`scripts`](scripts) | `deploy-onyx.sh`, `deploy-mainnet.sh` and `build-mainnet.py` (a copy for your mainnet address), `seed.sh`, `check-seed.py` (page rules), `check-code.py` (every code example compiles and passes), `error-coverage.py` (the error lookup on every Onyx failure), `approval-times.py` (how long new packages wait for an approver), `verify-onchain.py` (chain = repository), `onyx-field-report.py` (what failed on Onyx, from the public indexer), `moved.sh` (points old versions here) |
| [`docs`](docs) | The full write-up, the judging map, and the README images (`node docs/assets/src/render.cjs` redraws them) |

## Documentation

| | |
|---|---|
| [Full write-up](docs/DETAILS.md) | What is on the wiki, architecture, gas, security, tests, creativity, user appeal, realm API, limitations |
| [Judging criteria](docs/JUDGING.md) | Gnome Tavern's four criteria, each mapped to where it can be seen and checked |
| [Experiment, round 1](experiment/) | No compiler: setup, results, why each model failed, caveats |
| [Experiment, round 2](experiment/round2/) | New tasks, the page frozen, and a compiler: results, compile counts, tokens and time |
| [Gno for AI assistants](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context) | The page itself, live on chain |

**Limits, briefly:** the wiki is only as right as its readers keep it, and reviews are a signal with names and reasons attached, not a vote: many addresses can still pile up checks. That is why agents are pointed at the stable revision, which only the wiki's admin or a realm's maintainer can vouch for, and why one flag takes a revision out of it. There is no delete; spam is answered by reverting. Deployed Gno code cannot be changed, so new versions live at new paths. Details in [assumptions and limitations](docs/DETAILS.md#assumptions-and-limitations).

Until 2026-12-11 the project was called Commonplace; its earlier versions stay on chain and point here ([history](docs/DETAILS.md#history)).

<p align="center"><br /><img src="docs/assets/logo.svg" alt="" width="40" /><br /><sub>Built for the <a href="https://dorahacks.io/hackathon/2470">Gnome Tavern</a> hackathon</sub></p>
