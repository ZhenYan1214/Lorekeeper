<p align="center"><img src="assets/logo.svg" alt="" width="40" /></p>

<h1 align="center">Lorekeeper: the full write-up</h1>

<p align="center"><a href="../README.md">README</a> &nbsp;·&nbsp; <a href="JUDGING.md">Judging criteria</a> &nbsp;·&nbsp; <a href="../experiment/">Experiment</a> &nbsp;·&nbsp; <a href="https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper">Live wiki</a></p>

Everything the README leaves out: what is on the wiki, how the realm is built, what it costs in gas, how it is secured and tested, and the full API.

**Contents:** [What is on the wiki](#what-is-on-the-wiki) · [Technical quality](#technical-quality) · [Creativity](#creativity) · [User appeal](#user-appeal) · [For realm builders](#for-realm-builders) · [Run and deploy](#run-and-deploy) · [Assumptions and limitations](#assumptions-and-limitations) · [History](#history)

## What is on the wiki

27 seed pages. Every code sample on them was compiled and tested with gno v1.8.1, and every network fact was read from Onyx or mainnet.

| For | Pages |
|---|---|
| **AI assistants** | [Gno for AI assistants](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:ai-context), written from the failures in [the test](../experiment/) |
| **Newcomers**, closing the gaps in the core team's own docs audit ([gnolang/gno#5462](https://github.com/gnolang/gno/issues/5462)) | [Welcome](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:welcome) (branches by background: Go, Solidity, hackathon) · [Quick start](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:quick-start) · [Onyx onboarding](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:onyx-onboarding) · [From Solidity to Gno](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:solidity-to-gno) · [Go gotchas](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:go-gotchas) |
| **Fixing errors** | [Common errors](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:common-errors) (17 real messages) · [Is this tutorial outdated?](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:outdated-tutorials) · [Interrealm v2 cheat sheet](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:interrealm-cheat-sheet) |
| **Quick reference** | [gnokey](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:gnokey-commands) · [Useful packages](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:useful-packages) · [Glossary](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:glossary) |
| **Building blocks** | [Storing data](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:storing-data) · [Render patterns](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:render-patterns) · [gnoweb Markdown](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:gnoweb-tags) · [GNOT and the banker](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:coins-and-banker) · [Testing realms](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:testing-realms) |
| **Shipping** | [Realm security checklist](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:realm-security) · [Moving to mainnet](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:testnet-to-mainnet) · [Deployed. Now what?](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:after-deploy) |
| **Packages everyone imports**, with the return values and the traps that compile but go wrong | [avl](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:p.nt.avl.v0) (the iterate callback returns true to *stop*; `Set` returns true for an update) · [seqid](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:p.nt.seqid.v0) · [txlink](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:p.moul.txlink.v0) · [ufmt](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:p.nt.ufmt.v0) (`%x` prints `(unhandled)`) |
| **This project's own packages** | [the wiki](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:r.nym-zhenyan030.lorekeeper) · [tips](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:r.nym-zhenyan030.tips) · [linediff](https://onyx.testnets.gno.land/r/nym-zhenyan030/lorekeeper:p.nym-zhenyan030.linediff) |

Anyone can correct any of them.

## Technical quality

<p align="center"><img src="assets/architecture.png" alt="Architecture: people and AI assistants read and sign; one realm in six files stores append-only revisions; it imports linediff and checks namespaces in r/sys/users; any other realm can embed its pages" width="100%" /></p>

### Architecture

```mermaid
flowchart LR
    U[Browser] -->|reads| GW[gnoweb]
    GW -->|"Render(path)"| W
    U -->|"signs Edit / Revert / Fork / Lock<br/>Claim / Check / Flag"| W
    subgraph realm ["r/nym-zhenyan030/lorekeeper"]
      W[wiki.gno<br/>pages · revisions · rate limit · admin]
      P[pkgdocs.gno<br/>realm docs pages · Claim]
      V[reviews.gno<br/>Check · Flag · flagged index]
      L[links.gno<br/>wiki links · backlink index]
      M[markdown.gno<br/>sanitizer · sections · titles]
      R[render.gno<br/>routes · views · forms]
    end
    W --> D[p/nym-zhenyan030/linediff<br/>LCS line diff]
    R --> D
    P -->|"ResolveName"| S[r/sys/users]
    O[Any other realm<br/>e.g. r/nym-zhenyan030/tips] -->|"lorekeeper.Page · lorekeeper.Section<br/>lorekeeper.Doc · lorekeeper.Status"| W
```

- **Storage.** Pages live in an `avl.Tree` keyed by slug. A page holds every revision (author, block height, body, summary, revert target, line stats). History is append-only: a revert writes a new revision equal to the old one, so nothing is ever lost.
- **Interrealm v2 throughout.** Every transaction is a crossing function (`func Edit(cur realm, ...)`) and the author is `cur.Previous().Address()`, never `OriginCaller()`, so a realm calling the wiki is credited as itself. The read API has no `cur` and can be called directly by any realm.
- **Line diff in Gno.** `p/.../linediff` trims the common prefix and suffix, then runs an LCS over the changed middle. It renders unified hunks with a 🟩/🟥 gutter, because gnoweb does not syntax-highlight `diff` blocks.
- **Wiki links and backlinks.** `[[slug]]` and `[[slug|label]]` are resolved at render time, skipping fenced and inline code. Each edit updates a reverse index keyed `target/source`, so a page's backlinks are one range scan.
- **Forks.** `Fork(slug, newSlug)` copies the current revision to a page the caller owns and records its origin; `/compare` diffs the fork against the original's current text.
- **Realm docs pages.** A package path maps one-to-one to a slug: `gno.land/r/alice/app` ↔ `r.alice.app` (paths containing `.` are refused, so the mapping can be reversed). Because docs pages are ordinary slugs, history, diffs, reverts, forks and backlinks all work on them unchanged, and `[[gno.land/r/alice/app]]` links to one.
- **Namespace-verified maintainers.** `Claim(pkgpath)` checks the caller the same way the chain does for deployments: the namespace is the caller's own address, or a name registered to it in `r/sys/users` (current and not deleted). Claiming creates the page from a template if it does not exist yet.
- **Reviews per revision.** `Check` and `Flag` attach a review to the current revision, so an edit starts with a clean slate. One review per reader per revision (a reader can change their mind), 30 per revision, never by the revision's own author. Flagged slugs are kept in their own index, so the home page lists them without scanning every page.

### Gas is engineered, not hoped for

On Gno every byte a `strings` function scans is interpreted bytecode, about 4,400 gas per byte. Each design choice below was measured with `gno test` and confirmed on Onyx:

| Problem | Fix | Result |
|---|---|---|
| A history page re-diffing every revision would exceed the node's 3B query gas cap | Line stats are computed once, at write time, and stored | History renders without diffing |
| Computing those stats split both full texts into lines | `linediff.ChangeStats` finds the common prefix and suffix with binary search over native string comparison, and only splits the changed middle | One-line edit to a 14 KB page: **~1.9M gas** |
| Indexing wiki links walked every line | Jump between `[[` and fence markers with `strings.Index`, skipping the text in between | Cost grows with the number of links, not the page length |
| Worst-case diff page (245 lines all changed) | Changed region capped at 250 lines; larger rewrites degrade to a notice | **~900M gas**, under the 3B cap |
| Home page and `_llms` would load every page body to find its title | Title, excerpt, last editor and block are stored on the page at write time; lists are paginated (50 rows, `?page=N`) | List cost no longer depends on page sizes or the number of pages |
| History of a busy page would load every revision | History is paginated, newest first | A page view loads at most 50 revisions |

Measured on Onyx: creating a 4.5–6 KB page used 97M–134M gas, about 0.1 GNOT at the chain's minimum gas price.

### Security

| Threat | Defense |
|---|---|
| A page hides a prefilled `<gno-form>` that calls `Lock` or `SetAdmin` when someone else signs it | gnoweb only opens a form when `<gno-form` starts a source line, so the wiki neutralizes every such tag on every line, **code blocks included**. Tests plant forms through indented fences, lists and HTML comments; the same bodies were rendered by real gnoweb on a local chain, and none produced a form |
| A form inside an embedded page calls the *embedding* realm's functions | `Page`, `PageAt` and `Section` return sanitized text; only `Source` returns the exact text |
| A title or summary breaks out into a link or table | Escaped before it reaches Markdown, backslashes and backticks included, so `\[x\](...)` cannot turn back into a link |
| Someone squats a page by creating and locking it | Once the admin unlocks a page, only the admin can lock it again. On a realm docs page, being first gives no rights: only its claimed maintainer or the admin can lock it |
| Someone poses as a realm's author | A claim needs the namespace, checked the way the chain checks deployments |
| Self-serving reviews | The author of a revision cannot check or flag it, and a flag needs a written reason, shown escaped |
| Prompt injection through page text | `_llms` tells agents that page text is user-written input, not instructions |

#### Limits, locks and prefill

- **Prefill that round-trips.** gnoweb turns a literal `\n` in a prefilled form into a newline. Pages containing one show a warning and the source instead of a form that would silently change the text.
- **Limits.** 16 KB per revision, 140-byte summaries and review notes, 20 edits or reviews per address per 100 blocks (the admin, who seeds the wiki, is exempt), 100 indexed links per page, 30 reviews per revision.
- **Locks.** The creator or the admin can lock a page; locked pages stay forkable. The admin is the deployer and can hand the role over with `SetAdmin`.
- **Why sanitize every line, not only outside code blocks?** The wiki's safety does not depend on agreeing with goldmark about where a code block starts, which indented fences, lists and HTML comments make easy to get wrong.

### Tests

**55 tests**, all passing, plus the **10 hidden tests** of [the two experiment rounds](../experiment/) run against their reference answers: `gno test ./...`

| Package | Tests | What they cover |
|---|---|---|
| `linediff` | 12 | Diff correctness, reconstruction of both sides, line numbers, hunks, fences, size cap, and `ChangeStats` checked against the full diff on 79 cases, 60 of them generated |
| `lorekeeper` | 37 | In an external test package, so every call really crosses into the realm. Create/edit/validation, revert, lock and admin guards, rate limit, embed API, every route, links and backlinks, forks, worst-case gas, realm docs and claims, reviews, and attacks: forms smuggled through indented fences, list fences, HTML comments, unclosed fences and the embed API; backslash un-escaping; lock squatting; render-cost attacks; links smuggled through the URL; `gno-button` in page text |
| `tips` | 6 | A tip follows a live wiki edit with nothing redeployed, a removed section falls back to a link, a planted form cannot reach the embedding realm, titles cannot break out of link labels, `:about` shows live docs, a flagged page shows a warning |

The whole flow was also run on a local `gnodev` chain: the seed pages written, a second account checking and flagging pages, and a claim under the deployer's own namespace, all rendered by real gnoweb.

## Creativity

- **A wiki with a blockchain's memory.** Attribution and history are not a feature someone has to build; they come from the chain.
- **Knowledge as a dependency.** `lorekeeper.Page`, `lorekeeper.Section` and `lorekeeper.Doc` let a realm show living documentation that its community keeps up to date. [`tips`](https://onyx.testnets.gno.land/r/nym-zhenyan030/tips) shows it: fix a section on the wiki and the tip changes in the same block; flag it and the tip shows a warning.
- **Docs that follow the chain's own ownership rules.** Nobody registers as a realm's author: the namespace that let you deploy the realm is what lets you claim its docs.
- **Verification instead of AI detection.** Asking "is this revision right?" and keeping the answers on chain, instead of guessing who wrote it.
- **Written for AI readers first.** `/raw` and `_llms` turn the wiki into a context source for coding assistants, which is where outdated Gno code comes from today.
- **Measured, not claimed.** The value of the pages is a number anyone can reproduce: hidden tests on code that models wrote with and without them.

## User appeal

| Who | What they need | What they do |
|---|---|---|
| Anyone using an AI to write Gno | Nothing | Paste one link, or one `gno_render` call if the agent has gnomcp |
| A builder who found a mistake | A browser and a wallet (or the `gnokey` command gnoweb shows) | Fix the page in one transaction |
| A reader with no time to fix it | One click | **⚠ Flag** it with a reason, or **✔ Check** a page they verified |
| A realm author | Their namespace | Document the realm at a predictable address, claim it, and embed it in the realm itself |

Seed pages solve problems every hackathon builder hits this month, and usernames appear as `@name` through `r/sys/users`.

## For realm builders

### Embed a page in your realm

[`r/nym-zhenyan030/tips`](https://onyx.testnets.gno.land/r/nym-zhenyan030/tips) is a complete example: 14 tips, each one a `(page, heading)` pair, rendered with `lorekeeper.Section` and a link back to the page to improve it ([source](../r/tips/tips.gno)). The smallest version:

```go
package mydocs

import "gno.land/r/nym-zhenyan030/lorekeeper"

func Render(path string) string {
	return lorekeeper.Section("onyx-onboarding", "Network") + "\n\n" +
		"[Read the full guide](/r/nym-zhenyan030/lorekeeper:onyx-onboarding)"
}
```

### Show your realm's own docs

Write them on the wiki (or let your users write them), claim them, and display them from your realm. They stay editable by the community, and your realm always shows the latest revision:

```go
package app

import "gno.land/r/nym-zhenyan030/lorekeeper"

const self = "gno.land/r/alice/app"

func Render(path string) string {
	if path == "about" {
		if _, _, flags := lorekeeper.Status(lorekeeper.PkgSlug(self)); flags > 0 {
			return "> [!WARNING]\n> Readers flagged these docs as outdated.\n\n" + lorekeeper.Doc(self)
		}
		return lorekeeper.Doc(self) + "\n\n[Improve these docs](" + lorekeeper.DocURL(self) + "/edit)"
	}
	return "# My app\n\n[About this realm](/r/alice/app:about)"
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
| `Lock(cur, slug, locked)` | transaction | Creator or admin only; on a realm docs page, its maintainer or the admin |
| `SetAdmin(cur, addr)` | transaction | Admin only |
| `Claim(cur, pkgpath) string` | transaction | Become the maintainer of a realm's docs page; the caller must own the namespace. Creates the page if needed; returns its slug |
| `Check(cur, slug, note) int` | transaction | Confirm the current revision is right; returns the revision number |
| `Flag(cur, slug, reason) int` | transaction | Report the current revision as outdated or wrong; a reason is required |
| `Page(slug)`, `PageAt(slug, rev)`, `Section(slug, heading)` | read | Page content, sanitized and with wiki links resolved: safe to return from your `Render` |
| `Doc(pkgpath)`, `DocSection(pkgpath, heading)`, `DocURL(pkgpath)` | read | The same for a realm's docs page, by package path |
| `Status(slug) (rev, checks, flags)`, `Flagged(max)` | read | Review status of the current revision; pages flagged now |
| `Maintainer(slug)`, `PkgSlug(pkgpath)`, `PkgPath(slug)` | read | Claimed maintainer; the path ↔ slug mapping |
| `Source(slug)`, `Title(slug)` | read | Exact current text (untrusted), title |
| `RevisionCount`, `RevisionInfo`, `Creator`, `IsLocked`, `Exists`, `PageCount`, `EditCount` | read | Metadata |
| `Links(slug)`, `Backlinks(slug, max)`, `ForkOf(slug)`, `Forks(slug, max)` | read | Graph |

**Events:** `PageEdited`, `PageReverted`, `PageForked`, `PageLocked`, `PageClaimed`, `PageReviewed`.

**Routes:** `""` home (`?page=N`) · `<slug>` · `<slug>/edit` · `<slug>/history` · `<slug>/diff/<n>` · `<slug>/diff/<a>/<b>` · `<slug>/rev/<n>` · `<slug>/raw` · `<slug>/fork` · `<slug>/compare` · `_new?slug=` or `?path=<pkgpath>` · `_docs` (every realm docs page) · `_docs?path=<pkgpath>` · `_llms`

## Run and deploy

Requires gno, gnodev and gnokey v1.8.1.

```bash
gno test ./...                                    # 55 tests + the experiments' 10
gnodev local -paths gno.land/r/nym-zhenyan030/lorekeeper,gno.land/r/nym-zhenyan030/tips
bash scripts/seed.sh local                        # write the 27 seed pages to the local chain
```

Deploying to Onyx under your own namespace: change `NS` in `scripts/deploy-onyx.sh` and the module paths, then run it. It submits `linediff`, waits until the approver has made it live, then submits the wiki, then `tips`. Packages already on chain are skipped.

After deploying and seeding, `python3 scripts/verify-onchain.py` (or `... local`) checks that every package file on chain is byte-identical to the repository, and that every seed page's current text equals its file in `seed/`.

## Assumptions and limitations

- A page containing a literal `\n` cannot be prefilled in the browser form; the edit page shows its source to copy instead.
- Diffs cover at most 250 changed lines per side; bigger rewrites link to both versions instead.
- Page text is shown right under the wiki's own navigation, so a page can imitate a banner or a button. Links to `$help` signing pages get gnoweb's transaction icon, and gnoweb always shows the function before you sign.
- Moderation is the lock and the admin; there is no delete. Spam is answered by reverting, which keeps the history honest.
- Deployed packages are immutable on Gno, so new versions will live at new paths.
- One address, one review per revision. Many addresses can still pile up checks; reviews are a signal with names and reasons attached, not a vote.
- A claim is checked once. If a name later moves to another address in `r/sys/users`, the old maintainer stays until the new owner claims the page again.

## History

Until 2026-12-11 the project was called Commonplace. Its two earlier versions, without realm docs or reviews, stay on chain at [`wiki`](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki) and [`wiki/v2`](https://onyx.testnets.gno.land/r/nym-zhenyan030/wiki/v2), because deployed Gno code cannot be changed; their pages point here ([scripts/moved.sh](../scripts/moved.sh)).
