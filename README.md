<p align="center">
  <img src="docs/assets/banner.png" alt="Lorekeeper: make your AI write Gno that compiles" width="100%" />
</p>

<h3 align="center">The knowledge base your AI reads before it writes Gno.<br />A wiki stored in a Gno realm, kept right by the builders who hit the errors.</h3>

<p align="center">
  <img src="https://img.shields.io/badge/gno-v1.8.1-e2b863?style=flat-square&labelColor=1f2124" alt="gno v1.8.1" />
  <img src="https://img.shields.io/badge/live_on-Onyx_testnet-e2b863?style=flat-square&labelColor=1f2124" alt="Live on the Onyx testnet" />
  <img src="https://img.shields.io/badge/AI_test-10%2F10_with,_0%2F10_without-a8dcc0?style=flat-square&labelColor=1f2124" alt="AI test: 10 of 10 with Lorekeeper, 0 of 10 without" />
  <img src="https://img.shields.io/badge/tests-55_%2B_10_hidden-a8dcc0?style=flat-square&labelColor=1f2124" alt="55 tests plus 10 hidden experiment tests" />
  <img src="https://img.shields.io/badge/one--line_edit-~1.9M_gas-a8dcc0?style=flat-square&labelColor=1f2124" alt="A one-line edit costs about 1.9M gas" />
  <img src="https://img.shields.io/badge/seed_pages-27-c9c2b4?style=flat-square&labelColor=1f2124" alt="27 seed pages" />
</p>

<p align="center">
  <a href="https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper"><b>Live wiki</b></a> &nbsp;·&nbsp;
  <a href="#try-it-in-30-seconds"><b>Try it in 30 seconds</b></a> &nbsp;·&nbsp;
  <a href="#quick-start">Quick start</a> &nbsp;·&nbsp;
  <a href="docs/DETAILS.md"><b>Full write-up</b></a> &nbsp;·&nbsp;
  <a href="docs/JUDGING.md">Judging criteria</a> &nbsp;·&nbsp;
  <a href="experiment/"><b>Experiment data</b></a> &nbsp;·&nbsp;
  <a href="https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context">AI page</a> &nbsp;·&nbsp;
  <a href="docs/DETAILS.md#realm-api">Realm API</a>
</p>

<p align="center"><sub>Gnome Tavern hackathon · every code sample on the wiki compiled and tested with gno v1.8.1, on mainnet and Onyx today</sub></p>

<br />

<p align="center"><img src="docs/assets/how-it-works.png" alt="A builder hits an error, fixes the page in one transaction (Edit, Check, Flag or Claim), and every AI assistant reads the fix through ai-context/raw or _llms" width="100%" /></p>

## Try it in 30 seconds

Paste this into Claude, ChatGPT or Cursor before you ask for Gno code:

```text
Before writing any Gno, read https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context/raw and follow it.
```

Using [gnomcp](https://mcp.gno.dev), the gno.land team's MCP server? There is nothing to install: tell your agent to `gno_render` `gno.land/r/nym-zhenyan030/lorekeeper:_llms`.

## What is new here

The gno.land team already ships the best Gno reference for agents, the [gnomcp skill](https://github.com/gnoverse/gno-mcp/tree/main/skills/gno). Its own docs say it is hand-distilled and "can drift as the language evolves", and by design it covers the language and the system realms. Lorekeeper adds the two layers a core team cannot write alone, on chain:

| Someone does this | What everyone else gets |
|---|---|
| A builder hits an error and **fixes the page** in the browser | One transaction later, every AI that reads the page gets the fix. The old text stays in the history, one click from a revert |
| A reader finds a mistake but has no time to fix it, and **⚠ flags** it with a reason | The page is marked in `_llms` and pinned to the top of the home page until someone fixes it. A wrong answer stops spreading |
| A reader verifies a page and **✔ checks** it | Agents see which revision was verified, by whom. The next edit starts with a clean slate |
| A realm author **claims** `r.alice.app`, the docs page of `gno.land/r/alice/app` | Anyone can still improve it, but only the owner of the `alice` namespace can lock it. An agent asked to call the realm reads it before guessing from the source |

Gno.land's own goal is to become "the world's open knowledge base" ([beta mainnet post](https://gno.land/r/gnoland/blog:p/beta-mainnet)). Lorekeeper is a small, working piece of that: knowledge with an owner, a history and a review on every line, readable by people and by their agents.

<details>
<summary><b>Design questions</b>: why on chain, why reviews instead of AI detection, why not only send fixes upstream, can someone deface a page</summary>

- **Why store a wiki on chain?** Attribution and history come for free and cannot be rewritten: every line traces to an address and a block. Docs ownership can follow the chain's own namespace rule. And other realms can import the docs: `lorekeeper.Section(...)` shows the latest text inside any realm, updated in the same block as the edit.
- **Why reviews, not AI detection?** Telling AI text from human text does not work. The gno.land team paused its own bounty program because "a large portion of entries are clearly AI-generated", and inaccurate. Asking "is this revision right?" and keeping the answers on chain does work.
- **Why not only send fixes upstream?** We do: writing the pages turned up problems in the official docs (the filetest example in `gno-testing.md` does not compile, and `gno-security-guide.md` checks `!cur.IsCurrent()`, which `gno-interrealm-v2.md` says is always true), and an issue for gno-mcp is drafted from the `tree.Get` failures. An upstream fix waits for a release; a wiki page changes in one block.
- **Can someone deface a page?** They can edit it, as on any wiki. Every revision is kept, anyone can revert, and pages can be locked. See [who can do what](#how-it-works) and the [threat table](docs/DETAILS.md#security).

</details>

## Evidence you can re-run

| Question | Answer | Check it |
|---|---|---|
| Does it help models write Gno that works? | Claude Sonnet and Haiku, five realms each, hidden tests, no compiler: **0 of 10 alone, 5 of 10 with the official skill, 10 of 10 with Lorekeeper** | [experiment/](experiment/) · `bash experiment/run.sh experiment/results/C-sonnet` |
| Was the page written to fit the test? | Round 2 used five new tasks with the page frozen beforehand: **10 of 10, every task right on the first compile** | [round 2](experiment/round2/) |
| Doesn't a compiler make it unnecessary? | With a compiler the official skill reaches 10 of 10 too, after **17 compiles; the 6 KB page needed 10**. With nothing, 3 of 10 after 25 | [round 2 logs](experiment/round2/) |
| Are the wiki's own code samples right? | Every sample compiled and tested with gno v1.8.1; each rule on the AI page links to its line in the gno source | [Gno for AI assistants](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context) |
| Is the realm itself solid? | **55 tests**, among them planted transactions, lock squatting and render-cost attacks; a one-line edit costs **~1.9M gas** | `gno test ./...` · [tests](docs/DETAILS.md#tests) · [gas](docs/DETAILS.md#gas-is-engineered-not-hoped-for) |
| Is what runs on chain this code? | Every deployed file and every seed page compared with this repository | `python3 scripts/verify-onchain.py` |

<p align="center"><img src="docs/assets/results.png" alt="Round 1, no compiler: on their own 0 of 10 realms passed, with the official gnomcp skill 5 of 10, with Lorekeeper 10 of 10" width="100%" /></p>

<p align="center"><img src="docs/assets/round2.png" alt="Round 2, with a compiler: nothing 3 of 10 after 25 compiles; official skill 10 of 10 after 17 compiles; the Lorekeeper AI page 10 of 10 after 10 compiles, every task right on the first compile" width="100%" /></p>

A small test, with honest caveats: one run per model and condition, and the same person wrote the tasks and the page. Both are [listed in full](experiment/), along with every file the models wrote.

## Why it matters

AI models learned an older Gno. These are the lines they actually wrote in the test, all of which fail on today's chain:

| What the model wrote | What happened | Where Lorekeeper fixes it |
|---|---|---|
| `import "std"` | `no such file or directory`. Haiku read it as a broken install and gave up, even with a compiler | [Common errors](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:common-errors) lists this exact message |
| `gno.land/p/demo/avl` | Not on chain: libraries now live under `p/nt/.../v0` | [AI page](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context), rule 4 |
| `runtime.PreviousRealm()` | Does not exist: the caller is `cur.Previous().Address()` | [AI page](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context), rule 3 |
| `v, ok := tree.Get(k)` | Does not compile: `Get` returns one value. **All five failures with the official skill** | [AI page](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context), rule 5, and [the `avl` page](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:p.nt.avl.v0) |

Each of these is a failed deploy, or a newcomer stuck on an error message. Gno changes faster than any model is retrained, so the fix has to live somewhere that changes as fast as the chain, and that anyone who hits the error can correct.

## How it works

<p align="center"><img src="docs/assets/architecture.png" alt="Architecture: people and AI assistants read and sign; one realm in six files stores append-only revisions; it imports linediff and checks namespaces in r/sys/users; any other realm can embed its pages" width="100%" /></p>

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
| **An AI agent** | Read any page as `/raw`, and every page's review status in `_llms` | Be told what to do by a page: `_llms` says page text is user input, not instructions |

</details>

## Demo

| | |
|---|---|
| Live wiki | **[onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper)** · Onyx testnet (`onyx-1`), no wallet needed to read |
| The page for AI assistants | **[Gno for AI assistants](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context)** · thirteen rules, each linked to its line in the gno source, and one realm that uses them all |
| Embed demo | [`r/nym-zhenyan030/tips`](https://onyx.testnets.gno.land/r/nym-zhenyan030/tips) · "Gno tip of the block": stores no text, reads each tip live from a wiki section, warns when it is flagged, and shows its own docs at [`:about`](https://onyx.testnets.gno.land/r/nym-zhenyan030/tips:about) |
| Line-diff package | [`p/nym-zhenyan030/linediff`](https://onyx.testnets.gno.land/p/nym-zhenyan030/linediff) · LCS line diff with a colored Markdown renderer, usable by any realm |
| 27 seed pages | For AI assistants, newcomers, error messages, building blocks, shipping, and the packages everyone imports: [the full list](docs/DETAILS.md#what-is-on-the-wiki) |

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
gno test ./...                                    # 55 tests + the experiments' 10
gnodev local -paths gno.land/r/nym-zhenyan030/lorekeeper,gno.land/r/nym-zhenyan030/tips
bash scripts/seed.sh local                        # write the 27 seed pages to the local chain
```

To deploy under your own namespace, change `NS` in `scripts/deploy-onyx.sh` and the module paths, then run it. Afterwards, `python3 scripts/verify-onchain.py` (or `... local`) checks that every package file on chain is byte-identical to the repository, and that every seed page's current text equals its file in `seed/`. More in [run and deploy](docs/DETAILS.md#run-and-deploy).

> **Building a realm?** Show living docs inside it. `lorekeeper.Section("onyx-onboarding", "Network")` returns the latest text of one section, sanitized and safe to return from your `Render`; `lorekeeper.Doc("gno.land/r/you/app")` returns your realm's own docs page, and `lorekeeper.Status(...)` tells you if readers flagged it. Copy-paste examples and the full API: [for realm builders](docs/DETAILS.md#for-realm-builders).

## Repository

| Path | What it is |
|---|---|
| [`r/lorekeeper`](r/lorekeeper) | The wiki realm: [`wiki.gno`](r/lorekeeper/wiki.gno) state and read API, [`render.gno`](r/lorekeeper/render.gno) every view, [`pkgdocs.gno`](r/lorekeeper/pkgdocs.gno) realm docs and `Claim`, [`reviews.gno`](r/lorekeeper/reviews.gno) `Check` and `Flag`, [`links.gno`](r/lorekeeper/links.gno) wiki links and backlinks, [`markdown.gno`](r/lorekeeper/markdown.gno) the sanitizer |
| [`p/linediff`](p/linediff) | Line diff: LCS, unified hunks, Markdown, `ChangeStats` |
| [`r/tips`](r/tips) | Embed demo: "Gno tip of the block", read live from the wiki |
| [`seed`](seed) | The 27 seed pages (20 guides, 7 package and realm docs), as Markdown |
| [`experiment`](experiment) | The AI test, both rounds: specs, hidden tests, every answer, every compile, grading scripts |
| [`scripts`](scripts) | `deploy-onyx.sh`, `seed.sh`, `check-seed.py` (page rules), `verify-onchain.py` (chain = repository), `moved.sh` (points old versions here) |
| [`docs`](docs) | The full write-up, the judging map, and the README images (`node docs/assets/src/render.cjs` redraws them) |

## Documentation

| | |
|---|---|
| [Full write-up](docs/DETAILS.md) | What is on the wiki, architecture, gas, security, tests, creativity, user appeal, realm API, limitations |
| [Judging criteria](docs/JUDGING.md) | Gnome Tavern's four criteria, each mapped to where it can be seen and checked |
| [Experiment, round 1](experiment/) | No compiler: setup, results, why each model failed, caveats |
| [Experiment, round 2](experiment/round2/) | New tasks, the page frozen, and a compiler: results, compile counts, tokens and time |
| [Gno for AI assistants](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context) | The page itself, live on chain |

**Limits, briefly:** the wiki is only as right as its readers keep it, and reviews are a signal with names and reasons attached, not a vote: many addresses can still pile up checks. There is no delete; spam is answered by reverting. Deployed Gno code cannot be changed, so new versions live at new paths. Details in [assumptions and limitations](docs/DETAILS.md#assumptions-and-limitations).

Until 2026-12-11 the project was called Commonplace; its earlier versions stay on chain and point here ([history](docs/DETAILS.md#history)).

<p align="center"><br /><img src="docs/assets/logo.svg" alt="" width="40" /><br /><sub>Built for the <a href="https://dorahacks.io/hackathon/2470">Gnome Tavern</a> hackathon</sub></p>
