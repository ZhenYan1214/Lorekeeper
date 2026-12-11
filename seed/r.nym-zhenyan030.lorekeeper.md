# Lorekeeper (this wiki)

**Package:** `gno.land/r/nym-zhenyan030/lorekeeper`

## What it does

A community knowledge base stored in one realm. gnoweb is both the reader and the editor: every edit is a transaction, every page keeps its full history with line diffs and one-call reverts, and any realm can embed any page. Every realm and package on the chain can have a docs page here, named after its path.

## How to use it

- Read: open any page. Edit: click **✏️ Edit**, change the text, sign `Edit(slug, body, summary)`.
- Document a realm: open `/r/nym-zhenyan030/lorekeeper:_new?path=gno.land/r/<namespace>/<name>`, or link it from any page with `[[gno.land/r/<namespace>/<name>]]`.
- Own the namespace? Call `Claim(pkgpath)` to become the verified maintainer of its page. Only the maintainer and the admin can lock it.
- Review: `Check(slug, note)` if the current revision is right, `Flag(slug, reason)` if it is outdated or wrong. The next edit starts with no reviews.
- Embed: `lorekeeper.Page(slug)`, `lorekeeper.Section(slug, heading)`, `lorekeeper.Doc(pkgpath)`, `lorekeeper.Status(slug)`. All are plain read functions, no `cross` needed, and the text comes back with gnoweb form tags neutralized.

## Gotchas

- `Source(slug)` returns the exact text, form tags included. Never return it from your own `Render`: use `Page` or `Doc`.
- A page with a literal backslash-n in it cannot be prefilled in the browser edit form; the edit page shows the source to copy instead.
- Edits are rate limited: 20 per address per 100 blocks.
- Diffs cover at most 250 changed lines per side.

## Changelog

- Lorekeeper (`r/nym-zhenyan030/lorekeeper`): docs pages for every realm and package, namespace-verified maintainers, Check and Flag reviews, an index written for AI agents.
- v2: the first public version, with history, diffs, reverts, forks and wiki links.

See also: [[gno.land/p/nym-zhenyan030/linediff]] and [[gno.land/r/nym-zhenyan030/tips]].
