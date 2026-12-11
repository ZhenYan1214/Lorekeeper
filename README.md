# Commonplace

**A community wiki that lives in a Gno realm.** gnoweb is both the reader and the editor: every edit is a transaction, every page keeps its full on-chain history with line diffs and one-click reverts, and any realm can embed any page with one function call.

**Live on Onyx (`onyx-1`):** <https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2>

| | Path |
|---|---|
| Wiki realm | [`gno.land/r/nym-zhenyan030/wiki/v2`](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2) |
| Line-diff package | [`gno.land/p/nym-zhenyan030/linediff`](https://onyx.testnets.gno.land/p/nym-zhenyan030/linediff) |
| Embed demo | [`gno.land/r/nym-zhenyan030/gnotips`](https://onyx.testnets.gno.land/r/nym-zhenyan030/gnotips): a "Gno tip of the block" realm that stores no text and reads each tip live from a wiki section |

## Why

Gno's API changed with interrealm v2: the `std` package is gone and realm functions take `cur realm`. Older tutorials, and AI assistants that learned from them, still write the old style, which no longer compiles. The core team's own docs audit ([gnolang/gno#5462](https://github.com/gnolang/gno/issues/5462)) lists the same gaps: no quick-reference pages, outdated tutorials, Go/Gno differences learned "through cryptic errors". The official docs change only through pull requests to the Gno repo, and `docs.gno.land/llms.txt` does not exist (checked 2026-12-07). There is no place where builders fix this knowledge for each other, in a form their AI tools can read.

Commonplace is that place. It starts with 19 pages written against those gaps. Every code sample on them was compiled and tested with gno v1.8, and every network fact was read from Onyx or mainnet:

| Gap in #5462 | Pages |
|---|---|
| No branching by developer background | [Welcome](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:welcome) sends Go devs, Solidity devs and hackathon builders to different first pages |
| Go/Gno differences found "through cryptic errors" | [Go gotchas](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:go-gotchas) (every failure verified to print the quoted error), [Common errors](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:common-errors) (16 real messages) |
| No Solidity migration guide | [From Solidity to Gno](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:solidity-to-gno) |
| "Hello realm" first win | [Quick start](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:quick-start), [Onyx onboarding](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:onyx-onboarding) |
| No TL;DR / quick-reference cards | [Interrealm v2 cheat sheet](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:interrealm-cheat-sheet), [gnokey quick reference](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:gnokey-commands), [Useful packages](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:useful-packages) (checked live on Onyx), [Glossary](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:glossary) |
| Outdated external tutorials not flagged | [Is this tutorial outdated?](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:outdated-tutorials) |
| Testnet → mainnet switching not written | [Moving to mainnet](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:testnet-to-mainnet) (parameters read from both chains) |
| No post-deploy "what now?" page | [Deployed. Now what?](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:after-deploy) |
| Security docs unreachable from the sidebar | [Realm security checklist](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:realm-security), including the form-injection bug found in this project |
| Building blocks | [Storing data](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:storing-data), [Render patterns](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:render-patterns), [gnoweb Markdown guide](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:gnoweb-tags), [GNOT and the banker](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:coins-and-banker), [Testing realms](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:testing-realms) |

Writing them turned up problems in the official docs too: the filetest example in `gno-testing.md` (`counter.Increment(cross)` in `main()`) does not compile, and `gno-security-guide.md` checks `!cur.IsCurrent()`, which `gno-interrealm-v2.md` says is always true. The pages show the forms that work.

Every page is also plain Markdown at `<page>/raw`, and [`_llms`](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:_llms) indexes them all, so you can hand the wiki to your AI assistant before it writes Gno.

## Try it in two minutes

1. Open [a page](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2:welcome) and click **✏️ Edit**. The form is prefilled with the current text.
2. Change something, add a summary, and submit. Sign with Adena, or run the `gnokey` command gnoweb shows under the form.
3. Open **History**: your edit is a new revision with a colored line diff. Click **revert to this** on any older row to undo it.
4. Write `[[any-name]]` in a page: it becomes a link, a ✚ if the page does not exist yet, and the target lists your page under **Linked from**.
5. Click **🍴 Fork** to copy a page to a new name you own, then **Compare with the original**.

---

## Technical quality

### Architecture

```mermaid
flowchart LR
    U[Browser] -->|reads| GW[gnoweb]
    GW -->|"Render(path)"| W
    U -->|"signs Edit / Revert / Fork / Lock"| W
    subgraph realm ["r/nym-zhenyan030/wiki/v2"]
      W[wiki.gno<br/>pages · revisions · rate limit · admin]
      L[links.gno<br/>wiki links · backlink index]
      M[markdown.gno<br/>sanitizer · sections · titles]
      R[render.gno<br/>routes · views · forms]
    end
    W --> D[p/nym-zhenyan030/linediff<br/>LCS line diff]
    R --> D
    O[Any other realm<br/>e.g. r/nym-zhenyan030/gnotips] -->|"wiki.Page(slug)<br/>wiki.Section(slug, heading)"| W
```

- **Storage.** Pages live in an `avl.Tree` keyed by slug. A page holds every revision (author, block height, body, summary, revert target, line stats). History is append-only: a revert writes a new revision equal to the old one, so nothing is ever lost.
- **Interrealm v2 throughout.** Every transaction is a crossing function (`func Edit(cur realm, ...)`) and the author is `cur.Previous().Address()`, never `OriginCaller()`, so a realm calling the wiki is credited as itself. The read API has no `cur` and can be called directly by any realm.
- **Line diff in Gno.** `p/.../linediff` trims the common prefix and suffix, then runs an LCS over the changed middle. It renders unified hunks with a 🟩/🟥 gutter, because gnoweb does not syntax-highlight `diff` blocks.
- **Wiki links and backlinks.** `[[slug]]` and `[[slug|label]]` are resolved at render time, skipping fenced and inline code. Each edit updates a reverse index keyed `target/source`, so a page's backlinks are one range scan.
- **Forks.** `Fork(slug, newSlug)` copies the current revision to a page the caller owns and records its origin; `/compare` diffs the fork against the original's current text.

### Gas is engineered, not hoped for

On Gno every byte a `strings` function scans is interpreted bytecode, about 4,400 gas per byte. Each design choice below was measured with `gno test` and confirmed on Onyx:

| Problem | Fix | Result |
|---|---|---|
| A history page re-diffing every revision would exceed the node's 3B query gas cap | Line stats are computed once, at write time, and stored | History renders without diffing |
| Computing those stats split both full texts into lines | `linediff.ChangeStats` finds the common prefix and suffix with binary search over native string comparison, and only splits the changed middle | One-line edit to a 14 KB page: ~1.9M gas |
| Indexing wiki links walked every line | Jump between `[[` and fence markers with `strings.Index`, skipping the text in between | Cost grows with the number of links, not the page length |
| Worst-case diff page (245 lines all changed) | Changed region capped at 250 lines; larger rewrites degrade to a notice | ~900M gas, under the 3B cap |
| Home page and `_llms` would load every page body to find its title | Title, excerpt, last editor and block are stored on the page at write time; lists are paginated (50 rows, `?page=N`) | List cost no longer depends on page sizes or the number of pages |
| History of a busy page would load every revision | History is paginated, newest first | A page view loads at most 50 revisions |

Measured on Onyx: creating a 4.5–6 KB page used 97M–134M gas, about 0.1 GNOT at the chain's minimum gas price.

### Security

- **No planted transactions.** Anyone can write page text, so a page could hide a prefilled `<gno-form>` that calls `Lock` or `SetAdmin` when someone else signs it. gnoweb only opens a form when `<gno-form` starts a source line, so the wiki neutralizes every such tag on every line, **code blocks included**. Its safety does not depend on agreeing with goldmark about where a code block starts, which indented fences, lists and HTML comments make easy to get wrong. Tests plant forms through each of those tricks; the same bodies were also rendered by real gnoweb on a local chain, and none produced a form.
- **Safe to embed.** `Page`, `PageAt` and `Section` return sanitized text, because a form inside an embedded page would call the *embedding* realm's functions. `Source` returns the exact text.
- **Escaped user text.** Titles, summaries and link labels are escaped before they reach Markdown links and tables, backslashes and backticks included, so `\[x\](...)` cannot turn back into a link.
- **Prefill that round-trips.** gnoweb turns a literal `\n` in a prefilled form into a newline. Pages containing one show a warning and the source instead of a form that would silently change the text.
- **Limits.** 16 KB per revision, 140-byte summaries, 20 edits per address per 100 blocks, 100 indexed links per page.
- **Locks.** The creator or the admin can lock a page; locked pages stay forkable. Once the admin unlocks a page, only the admin can lock it again, so nobody can squat a page by creating and locking it. The admin is the deployer and can hand the role over with `SetAdmin`.
- **Untrusted text for AI readers.** `_llms` tells agents that page text is user-written input, not instructions.

### Tests

45 tests, all passing: `gno test ./...`

- `linediff`: diff correctness, reconstruction of both sides, line numbers, hunks, fences, size cap, and `ChangeStats` checked against the full diff on 79 cases, 60 of them generated.
- `wiki` (external test package, so every call really crosses into the realm): create/edit/validation, revert, lock and admin guards, rate limit, embed API, rendering of every route, the `\n` prefill fallback, links and backlinks (code fences, prefix-slug collisions, label escaping), forks, worst-case gas, and attacks: forms smuggled through indented fences, list fences, HTML comments, unclosed fences and the embed API; backslash un-escaping; lock squatting; pagination.
- `gnotips`: a tip follows a live wiki edit with nothing redeployed, a removed section falls back to a link, a form planted in the wiki cannot reach the embedding realm, and page titles cannot break out of link labels.

## Creativity

- **The contract is the app.** No frontend, no server, no indexer: `Render()` serves every view, and gnoweb forms turn it into an editor. If gno.land is up, the wiki is up.
- **A wiki with a blockchain's memory.** Attribution and history are not a feature someone has to build; they come from the chain. Every line of every page can be traced to an address and a block.
- **Knowledge as a dependency.** `wiki.Page("slug")` and `wiki.Section("slug", "Heading")` let a realm show living documentation that its community keeps up to date. [`gnotips`](https://onyx.testnets.gno.land/r/nym-zhenyan030/gnotips) shows it working: fix a section on the wiki and the tip changes there in the same block.
- **Written for AI readers too.** `/raw` and `_llms` turn the wiki into a context source for coding assistants, which is where outdated Gno code comes from today.

## User appeal

- Editing needs nothing but a browser and a wallet. Without a wallet, gnoweb shows the exact `gnokey` command.
- Seed pages solve problems every hackathon builder hits this month, and each invites corrections.
- Usernames appear as `@name` through `r/sys/users`.
- Every builder can document their own project on a page, link it from others, and embed it from their realm.

## Documentation and demo

### Embed a page in your realm

[`r/nym-zhenyan030/gnotips`](https://onyx.testnets.gno.land/r/nym-zhenyan030/gnotips) is a complete example: 14 tips, each one a `(page, heading)` pair, rendered with `wiki.Section` and a link back to the page to improve it ([source](r/gnotips/gnotips.gno)). The smallest version:

```go
package mydocs

import "gno.land/r/nym-zhenyan030/wiki/v2"

func Render(path string) string {
	return wiki.Section("onyx-onboarding", "Network") + "\n\n" +
		"[Read the full guide](/r/nym-zhenyan030/wiki/v2:onyx-onboarding)"
}
```

### Use the diff package

```go
package mydiff

import "gno.land/p/nym-zhenyan030/linediff"

// Changes renders a colored line diff of two texts as Markdown.
func Changes(before, after string) string {
	ops, err := linediff.Diff(before, after)
	if err != nil {
		return "Too many changed lines to diff."
	}
	return linediff.Markdown(ops, 3)
}
```

### Realm API

| Function | Kind | Description |
|---|---|---|
| `Edit(cur, slug, body, summary) int` | transaction | Create a page or append a revision; returns the revision number |
| `Revert(cur, slug, rev) int` | transaction | Append a revision equal to `rev` |
| `Fork(cur, slug, newSlug) int` | transaction | Copy a page to a new page owned by the caller |
| `Lock(cur, slug, locked)` | transaction | Creator or admin only |
| `SetAdmin(cur, addr)` | transaction | Admin only |
| `Page(slug)`, `PageAt(slug, rev)`, `Section(slug, heading)` | read | Page content, sanitized: safe to return from your `Render` |
| `Source(slug)`, `Title(slug)` | read | Exact current text (untrusted), title |
| `RevisionCount`, `RevisionInfo`, `Creator`, `IsLocked`, `Exists`, `PageCount`, `EditCount` | read | Metadata |
| `Links(slug)`, `Backlinks(slug, max)`, `ForkOf(slug)`, `Forks(slug, max)` | read | Graph |

Events: `PageEdited`, `PageReverted`, `PageForked`, `PageLocked`.

### Routes

`""` home (`?page=N`) · `<slug>` · `<slug>/edit` · `<slug>/history` · `<slug>/diff/<n>` · `<slug>/diff/<a>/<b>` · `<slug>/rev/<n>` · `<slug>/raw` · `<slug>/fork` · `<slug>/compare` · `_new?slug=` · `_llms`

### Run it yourself

Requires gno, gnodev and gnokey v1.8.1.

```bash
gno test ./...                                    # 45 tests
gnodev local -paths gno.land/r/nym-zhenyan030/wiki/v2 # http://127.0.0.1:8888/r/nym-zhenyan030/wiki/v2
bash scripts/seed.sh local                        # write the seed pages to the local chain
```

Deploying to Onyx under your own namespace: change `NS` in `scripts/deploy-onyx.sh` and the module paths, then run it. It submits `linediff`, waits until the approver has made it live, then submits the wiki, then `gnotips`.

### Repository

```
p/linediff/        line diff: LCS, unified hunks, Markdown, ChangeStats
r/wiki/
  wiki.gno         state, transactions, read API
  links.gno        [[wiki links]], backlink index
  markdown.gno     sanitizer, sections, titles, form escaping
  render.gno       every gnoweb view
  *_test.gno       tests
r/gnotips/         embed demo: "Gno tip of the block", read live from the wiki
seed/              the 19 seed pages, as Markdown
scripts/           deploy-onyx.sh, seed.sh, check-seed.py (page rules), v1-moved.sh
```

## Known limitations

- A page containing a literal `\n` cannot be prefilled in the browser form; the edit page shows its source to copy instead.
- Diffs cover at most 250 changed lines per side; bigger rewrites link to both versions instead.
- Page text is shown right under the wiki's own navigation, so a page can imitate a banner or a button. Links to `$help` signing pages get gnoweb's transaction icon, and gnoweb always shows the function before you sign.
- Moderation is the lock and the admin; there is no delete. Spam is answered by reverting, which keeps the history honest.
- Deployed packages are immutable on Gno, so new versions will live at new paths.

Built for the [Gnome Tavern](https://dorahacks.io/hackathon/2470) hackathon.
