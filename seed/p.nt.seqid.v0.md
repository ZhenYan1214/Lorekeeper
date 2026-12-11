# seqid

**Package:** `gno.land/p/nt/seqid/v0`

## What it does

Sequential ids that sort correctly as `avl.Tree` keys. `strconv.Itoa(n)` keys sort as text (`"10"` before `"9"`); `seqid` strings sort like the numbers.

## How to use it

```go
import (
	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/seqid/v0"
)

var (
	nextID seqid.ID // the zero value is ready: the first Next() returns 1
	posts  avl.Tree // seqid string -> *Post
)

func add(p *Post) string {
	id := nextID.Next().String() // "0000001", "0000002", ...
	posts.Set(id, p)
	return id
}
```

- `Next()` adds 1 and returns the new id. It panics on overflow; `TryNext()` returns `(ID, bool)` instead.
- `String()` is 7 characters for ids below 2^34 (`0000001`), 13 after that. Ordering always matches the numbers.
- `Binary()` is an 8-byte big-endian string: shorter, but not readable in a URL.
- `FromString(s)` parses a `String()` back into an `ID`, and `FromBinary(b)` a `Binary()`.

## Gotchas

- `ID` is a `uint64`. Print it with `uint64(id)` or `id.String()`, not as an `int`.
- `FromString` is case-insensitive and treats some look-alike letters as digits (`L` and `I` as 1, `O` as 0). When an id comes from a user, parse it with `FromString`, then use `.String()` as the key, never the raw input.

Checked with `gno test` on v1.8.1. Source: [seqid.gno](https://github.com/gnolang/gno/blob/v1.8.1/examples/gno.land/p/nt/seqid/v0/seqid.gno).
