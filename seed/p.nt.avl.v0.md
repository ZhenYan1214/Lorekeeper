# avl

**Package:** `gno.land/p/nt/avl/v0`

## What it does

A sorted key-value tree with string keys. It is the usual way to store anything that grows in a realm: only the nodes on the path to a key are loaded, while a `map` is loaded and saved whole, and its iteration order is not sorted.

## How to use it

```go
import "gno.land/p/nt/avl/v0"

var scores avl.Tree // the zero value is an empty tree: no constructor needed

func add(who string, pts int) {
	prev, _ := scores.Get(who).(int) // Get returns ONE value: nil when absent
	scores.Set(who, prev+pts)
}

func names() []string {
	var out []string
	scores.Iterate("", "", func(key string, value any) bool {
		out = append(out, key)
		return false // false = keep going, true = stop
	})
	return out
}
```

| Method | Returns |
|---|---|
| `Get(key)` | `any`: the value, or `nil` if the key is absent |
| `Has(key)` | `bool` |
| `Set(key, value)` | `bool`: **true if the key already existed** (an update), false if it is new |
| `Remove(key)` | `(value any, removed bool)` |
| `Size()` | `int` |
| `GetByIndex(i)` | `(key string, value any)`, the i-th key in sorted order |
| `Iterate(start, end, cb)` / `ReverseIterate` | `Iterate` visits keys in `[start, end)`, ascending; `ReverseIterate` visits `[start, end]`, descending, both bounds included. `""` means no bound |
| `IterateByOffset(offset, count, cb)` / `ReverseIterateByOffset` | for pages: skip `offset`, visit `count` |

## Gotchas

- `v, ok := tree.Get(k)` does not compile: Get returns one value. Use `v, ok := tree.Get(k).(T)`; `ok` is false both when the key is absent and when the value has another type.
- A key stored with a `nil` value looks absent to `Get`. Use `Has` when that matters.
- The iterate callback returns **true to stop**, false to continue. Returning true by habit visits only the first key.
- `end` is exclusive: `Iterate("b", "d", cb)` visits `b` and `c`, not `d`.
- Keys sort as strings: `"10"` comes before `"9"`. For numeric order, zero-pad the key or use `gno.land/p/nt/seqid/v0`.
- `Set` returns true for an update, not for a successful insert.

Checked with `gno test` on v1.8.1. Source: [tree.gno](https://github.com/gnolang/gno/blob/v1.8.1/examples/gno.land/p/nt/avl/v0/tree.gno).
