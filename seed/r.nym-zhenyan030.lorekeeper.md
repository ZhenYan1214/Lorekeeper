# Lorekeeper (this wiki)

**Package:** `gno.land/r/nym-zhenyan030/lorekeeper`

## What it does

A community knowledge base stored in one realm. gnoweb is both the reader and the editor: every edit is a transaction, every page keeps its full history with line diffs and one-call reverts, and any realm can embed any page. Every realm and package on the chain can have a docs page here, named after its path.

## How to use it

- Read: open any page. Edit: click **✏️ Edit**, change the text, sign `Edit(slug, body, summary)`.
- Document a realm: open `/r/nym-zhenyan030/lorekeeper:_new?path=gno.land/r/<namespace>/<name>`, or link it from any page with `[[gno.land/r/<namespace>/<name>]]`.
- Own the namespace? Call `Claim(pkgpath)` to become the verified maintainer of its page. Only the maintainer and the admin can lock it.
- Review: `Check(slug, rev, note)` if revision `rev` is right, `Flag(slug, rev, reason)` if it is outdated or wrong. Both name the revision you read and fail if the page changed since. The page's maintainer or the admin can `Dismiss(slug, rev)` flags that turned out wrong.
- Agents: read `<slug>/stable/raw` before acting on a page. It serves the latest revision that the admin or the page's maintainer wrote or checked and that neither of them has flagged, so a stranger's fresh edit cannot steer an agent. A reader's flag adds a warning to it.
- Embed: `lorekeeper.StablePage(slug)` and `lorekeeper.StableSection(slug, heading)` for reviewed text, `lorekeeper.Page(slug)`, `lorekeeper.Section(slug, heading)` and `lorekeeper.Doc(pkgpath)` for the newest, `lorekeeper.Status(slug)` for the review counts. All are plain read functions, no `cross` needed, and the text comes back through the chain's sanitizer (`gno.land/p/nt/markdown/sanitize/v0`): it can be returned from your own `Render`.

Measured on a local chain running gno v1.9.0; the deposit is the storage the call adds, at 100 ugnot per byte. Use `-simulate only` for your own page sizes.

| Function | Arguments | Send coins? | Who can call | Gas used | Storage deposit |
|---|---|---|---|---|---|
| `Edit` (new 1 KB page) | `slug, body, summary string` | no | anyone, unless the page is locked | 23M | ~0.83 GNOT |
| `Edit` (one more line) | same | no | same | 21M | ~0.25 GNOT |
| `Edit` (one more line, 14 KB page) | same | no | same | 141M | ~1.57 GNOT |
| `Check` | `slug string, rev int, note string` | no | anyone but the revision's author | 9M | ~0.15 GNOT |
| `Flag` | `slug string, rev int, reason string` (reason required) | no | anyone but the revision's author | 10M | ~0.20 GNOT |
| `Dismiss` | `slug string, rev int` | no | the page's maintainer or the admin | 9M | none |
| `Revert` | `slug string, rev int` | no | anyone, unless locked | 20M | ~0.23 GNOT |
| `Fork` | `slug, newSlug string` | no | anyone | 23M | ~0.93 GNOT |
| `Claim` | `pkgpath string` | no | the owner of the namespace | not measured on 1.9 | about a new page |

## Gotchas

- Every revision stores the whole page, so the deposit follows the page's size, not the size of your change: one more line on a 14 KB page locks about 1.57 GNOT. The edit form says what a save will cost.
- A new page takes about 7 KB before its text, and the first link to a page from anywhere about 2 KB. More links to a page that is already linked cost a few bytes each.
- `Source(slug)` and `SourceAt(slug, rev)` return the exact text, form tags included. Never return them from your own `Render`: use `Page`, `StablePage` or `Doc`.
- Page text cannot draw alerts, columns, frames, details, buttons or forms: the sanitizer escapes them. Headings, lists, tables, images, code, math and (on gno 1.9) `mermaid` diagrams stay. The wiki's own [live demo](/r/nym-zhenyan030/lorekeeper:_markdown) shows the blocks drawn.
- A page with a literal backslash-n in it cannot be prefilled in the browser edit form; the edit page shows the source to copy instead.
- The pages `ai-context`, `common-errors`, `onyx-field-report` and `welcome` can only be created by the admin; once they exist anyone can edit them.
- There is no delete. The admin can take a page off the lists with `Unlist`; its history stays readable.
- Deployed code cannot be changed. If a fixed version is ever deployed elsewhere, the admin calls `Retire(successor)`: writes stop, every page points to the new realm, and `Slugs`, `RevisionCount` and `SourceAt` let anyone copy the whole history out.
- The line counts next to a revision cover at most 80 changed lines; a diff view covers at most 250 per side.

## Changelog

- Lorekeeper (`r/nym-zhenyan030/lorekeeper`): docs pages for every realm and package, namespace-verified maintainers, Check and Flag reviews that name a revision, a stable revision per page, an error lookup, an index written for AI agents, page text passed through the chain's own sanitizer.
- v2: the first public version, with history, diffs, reverts, forks and wiki links.

See also: [[gno.land/p/nym-zhenyan030/linediff]] and [[gno.land/r/nym-zhenyan030/tips]].
