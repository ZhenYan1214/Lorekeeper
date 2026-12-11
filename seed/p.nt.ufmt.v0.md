# ufmt

**Package:** `gno.land/p/nt/ufmt/v0`

## What it does

A small `fmt`. Realms cannot import `fmt`; use `ufmt` for `Sprintf`, `Sprint`, `Sprintln` and `Errorf`, or `strconv` for single numbers.

## How to use it

```go
import "gno.land/p/nt/ufmt/v0"

func line(name string, votes int, share float64) string {
	return ufmt.Sprintf("%s: %d votes (%.1f%%)", name, votes, share)
}

func check(n int) error {
	if n < 0 {
		return ufmt.Errorf("negative: %d", n)
	}
	return nil
}
```

Verbs that work: `%s`, `%d`, `%t`, `%q`, `%v` on basic types, `%f`/`%e`/`%g` with width and precision (`%5.2f`), `%c`, `%T`, and `%%`. An `address` prints with `%s`.

## Gotchas

- `%x` on an integer prints `(unhandled)`, and so does `%v` on a slice. Use `strconv.FormatInt(n, 16)`, and loop over slices yourself.
- There is no `%+v` or `%#v` struct printing. Write the fields out.
- `Printf` and `Println` write nowhere useful in a realm: build strings with `Sprintf` and return them from `Render`.

Checked with `gno test` on v1.8.1. Source: [ufmt.gno](https://github.com/gnolang/gno/blob/v1.8.1/examples/gno.land/p/nt/ufmt/v0/ufmt.gno).
