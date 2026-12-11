# linediff

**Package:** `gno.land/p/nym-zhenyan030/linediff`

## What it does

Line diffs in pure Gno: the common prefix and suffix are trimmed, then an LCS runs over the changed middle. It renders unified hunks with a 🟩/🟥 gutter, because gnoweb does not color `diff` code blocks.

## How to use it

```go
import "gno.land/p/nym-zhenyan030/linediff"

func Changes(before, after string) string {
	ops, err := linediff.Diff(before, after)
	if err != nil {
		return "Too many changed lines to diff."
	}
	return linediff.Markdown(ops, 3) // 3 lines of context
}
```

- `Stats(ops)` returns the added and removed line counts of a diff.
- `ChangeStats(before, after, maxLines)` returns the same counts. It finds the common prefix and suffix by binary search first and only splits the changed middle into lines, so a small edit to a large text stays cheap. Use it when you only need the numbers, for example at write time.
- `DiffLimit(before, after, maxLines)` is `Diff` with a tighter cap than `MaxLines` (250).

## Gotchas

- Every byte a string function scans costs gas. Diffing two large texts inside a transaction is expensive; compute what you can once, at write time, and store it.
- `Diff` returns `ErrTooLarge` when the changed region is longer than `MaxLines` on either side, instead of running out of gas.

## Changelog

- Used by [[gno.land/r/nym-zhenyan030/lorekeeper]] for every history and diff page.
