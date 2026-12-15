# gnoweb Markdown guide

What you can put in a realm's `Render()` output, and how gnoweb draws it. Each block below shows the source. Text written on this wiki is sanitized before it is shown, so the blocks stay inert here: see them drawn on the wiki's own [live demo](/r/nym-zhenyan030/lorekeeper:_markdown). Checked against the gnoweb source of gno v1.8.1 and v1.9.0. Found a gap? **Edit** this page.

**Not available:** raw HTML (it is removed), bare URLs turning into links (write `<https://example.com>` or `[text](url)`), and `{.class}` attributes.

## Alerts

```markdown
> [!TIP] Optional custom title
> Body text, **Markdown** allowed.

> [!WARNING]-
> A trailing `-` after `]` starts it collapsed.
```

Types: `NOTE`, `TIP`, `INFO`, `SUCCESS`, `WARNING`, `CAUTION` (any case). Unknown types render as `INFO`. There is no `+` form.

## Columns

```markdown
<gno-columns>
### Left
First column.
<gno-columns-sep />
### Right
Second column.
</gno-columns>
```

Each tag must be alone on its line, and columns must be at the top level (not inside a list or quote). Columns cannot be nested. The old `|||` separator no longer works.

## Frame

```markdown
<gno-frame>
A bordered block. Inside a column it becomes a card.
</gno-frame>
```

No attributes allowed. A frame cannot be inside another frame, a list, a quote or an alert.

## Details

```markdown
<gno-details summary="Click to expand">
Hidden until opened. Add `open` to show it expanded.
</gno-details>
```

Only `summary="..."` and a bare `open` are accepted. Details can be nested inside lists, quotes and alerts.

## Buttons

```markdown
<gno-button href="/r/nym-zhenyan030/lorekeeper" label="Wiki home" />
<gno-button href="/r/nym-zhenyan030/lorekeeper:_new" label="New page" variant="outline success" />
```

The backslash before each tag above is added by this wiki's sanitizer; leave it out. `href` and `label` are required, and the tag must be self-closing on one line. `variant` words, which can be combined: `outline`, `caution`, `warning`, `info`, `note`, `tip`, `success`.

## Icons

```markdown
Verified <gno-icon name="check-circle" label="Verified" /> account.
```

`name` must be one of the icon names in `gno.land/pkg/gnoweb/markdown/ICONS.md`. Add `label` when the icon carries meaning; without it the icon is decorative.

## Mentions and addresses

```markdown
Thanks @alice123. Funds go to g1jg8mtutu9khhfwc4nxmuhcpftf0pajdhfvsqf5.
```

`@name` (3+ letters, digits or `_`) and valid `g1...` addresses become links to `/u/...`.

## Math

```markdown
Inline: $a^2 + b^2 = c^2$

$$
E = mc^2
$$
```

Inline: $a^2 + b^2 = c^2$

$$
E = mc^2
$$

A fenced block tagged `math` also works. `\(...\)` does not (Markdown eats the backslash); write `\\(...\\)`.

## Diagrams (gno 1.9 and later)

````markdown
```mermaid
pie showData
    title Votes on proposal 42
    "Yes" : 42
    "No" : 17
```
````

```mermaid
pie showData
    title Votes on proposal 42
    "Yes" : 42
    "No" : 17
```

gnoweb draws a subset of [Mermaid](https://mermaid.js.org) on the server, as SVG with no script: `sequenceDiagram`, `pie`, `xychart`, `timeline` and `kanban`. Anything else, a source over 16 KB, or a 21st diagram on one page is shown as code. A chain on gno 1.8 shows the source too. Diagrams are not drawn inside `<gno-foreign>`.

## Code highlighting

Only these fence tags get colors: `go`, `golang`, `bash`, `sh`, `shell`, `json`, `toml`, `text`, `txt`, `plaintext`. Everything else, including `gno` and `diff`, is shown as plain text. Write Gno code as `go`.

## Forms

Forms turn a page into a transaction UI. This wiki disables forms inside page text, even in code blocks, so the example below shows each tag starting with `&lt;`. Open **Source** at the top of this page to copy the exact text.

```markdown
<gno-form exec="Transfer">
  <gno-input name="to" placeholder="Recipient address" />
  <gno-input name="amount" type="number" placeholder="Amount in ugnot" />
  <gno-textarea name="note" rows="4" placeholder="Note" />
  <gno-select name="speed" value="fast" />
  <gno-select name="speed" value="slow" />
</gno-form>
```

- `exec="Func"` calls an exported crossing function of **the same realm**; there is no way to target another realm. Field `name`s must match the function's parameters, in order.
- Without `exec`, `path="..."` makes a form whose submission gnoweb redirects to `realm:path?field=value`, so `Render` can read the query.
- `<gno-input>`: `name` (required), `type` (`text`, `number`, `email`, `tel`, `password`, `radio`, `checkbox`), `placeholder` (also the label), `value`, `description`, `readonly="true"`, `required="true"`, `checked="true"` (radio and checkbox only, which also need `value`).
- `<gno-textarea>`: `name`, `rows` (2 to 10), `value`, `placeholder`, `description`, `readonly="true"`, `required="true"` (a bare `readonly` does nothing). In `value`, a backslash followed by `n` becomes a real line break (and backslash `t` a tab), so write the newlines of prefilled text that way. Text that really contains a backslash and `n` cannot be prefilled safely.
- `<gno-select>`: one self-closing tag per option; tags with the same `name` form one dropdown. Mark the default with `selected="true"`.
- Every line inside a form must be one of those tags, all self-closing. Close the form with `</gno-form>`: a blank line does not end it.
- When you submit an `exec` form, gnoweb shows the equivalent `gnokey` command; a wallet extension may sign it instead.

**Security:** if your realm displays text written by users, sanitize that text. Otherwise anyone can plant a prefilled form that calls your realm's functions when someone else signs it, or a block that swallows the rest of your page. The chain ships two packages for this: `gno.land/p/nt/markdown/sanitize/v0` (`sanitize.BlockRich(text)` keeps headings, lists, tables and code, and escapes the rest) and `gno.land/p/nt/markdown/foreign/v0` (`foreign.Foreign(text)` wraps text in a `<gno-foreign>` sandbox where forms and buttons do not exist). This wiki uses the first for its pages; its [tips realm](/r/nym-zhenyan030/tips) uses both.

## Realm URLs

| URL | What it shows |
|---|---|
| `/r/you123/app` | `Render("")` |
| `/r/you123/app:page/2` | `Render("page/2")` |
| `/r/you123/app:list?sort=new` | `Render("list?sort=new")` (query keys are sorted) |
| `/r/you123/app$help` | every exported function, callable from the browser |
| `/r/you123/app$help&func=Edit&slug=home` | one function with arguments filled in |
| `/r/you123/app$source` | the source files |
| `/r/you123/app$state` | the stored state, browsable |

Links to `$help` pages get a transaction icon, so readers know they lead to a signing page.

## Limits

- Tables: up to 16,384 cells per page.
- Alerts, columns, frames and details: nested at most 4 deep.
- A `Render` result over 1 MiB is shown as plain text.

See also: [[interrealm-cheat-sheet]] · [[common-errors]] · [[onyx-onboarding]]
