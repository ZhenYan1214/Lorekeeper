# Render patterns

How to build a realm's web UI with `func Render(path string) string`: routes, query strings, links, pagination and transaction links. Checked against gno v1.8.1 and gnoweb's source.

## What Render receives

| Browser URL | `Render` gets |
|---|---|
| `/r/you123/notes` | `""` |
| `/r/you123/notes:note/0000001` | `"note/0000001"` |
| `/r/you123/notes?page=2` | `"?page=2"` |
| `/r/you123/notes:list?sort=new&a=1` | `"list?a=1&sort=new"` (keys sorted, values URL-encoded) |

Split off the query with `strings.Cut(path, "?")` and decode it with `url.ParseQuery` from the standard `net/url` package. Links between views are plain Markdown links to those URLs.

## Rules

- **Route on the path yourself** (`strings.Cut`, `strings.Split`, a `switch`), or use `gno.land/p/nt/mux/v0` (below). Return a "not found" page for anything else instead of panicking.
- **Use `gno.land/p/nt/ufmt/v0` for formatting.** `fmt` cannot be imported in realm code (`unknown import path "fmt"`). `strconv` and `strings` work as in Go.
- **Keep Render cheap.** It runs as a query with a gas limit that each node sets. Never loop over a list that users can grow: page through an `avl.Tree` with `IterateByOffset` or `ReverseIterateByOffset`, and compute counts, sorted indexes and excerpts when data is written.
- **Escape user text** with `gno.land/p/nt/markdown/sanitize/v0`: `InlineText` in link text and headings, `TableCell` in tables, `Block` for bodies. Form tags in user text need more: see [[realm-security]].
- **Transaction links:** `gno.land/p/moul/txlink/v0` builds links to gnoweb's `$help` page, where the reader signs the call.
- **Forms:** a `gno-form` tag with `exec="Add"` puts a form for your realm's `Add` function on the page, one field per parameter. Without `exec`, a `path` attribute makes a form that gnoweb redirects to `realm:path?field=value`, so `Render` reads the fields as a query string. Tags and attributes: [[gnoweb-tags]].

## txlink

| Code | Link |
|---|---|
| `txlink.Call("Add")` | `/r/you123/notes$help&func=Add` |
| `txlink.Call("Add", "text", "hello world")` | `/r/you123/notes$help&func=Add&text=hello+world` |
| `txlink.NewLink("Tip").SetSend("1000ugnot").URL()` | `/r/you123/notes$help&func=Tip&.send=1000ugnot` |

`txlink.Call` takes the path from the current realm. Called from an external test (package `notes_test`), that is the test package, and the link comes out as `/r/you123/notes_test$help&func=Add`. `txlink.Realm("gno.land/r/you123/notes").Call(...)` names the realm and gives the same link everywhere.

## Example: two routes and pagination

A notes realm: the home page lists notes, newest first, 5 per page, with Newer/Older links; `note/<id>` shows one note. It passes `gno lint` and an external test of every route.

```go
package notes

import (
	"net/url"
	"strconv"
	"strings"

	"gno.land/p/moul/txlink/v0"
	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/markdown/sanitize/v0"
	"gno.land/p/nt/seqid/v0"
	"gno.land/p/nt/ufmt/v0"
)

const (
	pkgPath  = "gno.land/r/you123/notes"
	base     = "/r/you123/notes"
	pageSize = 5
	nl       = `
`
)

type note struct {
	author address
	text   string
}

var (
	notes = avl.NewTree() // seqid string -> *note, oldest first
	ids   seqid.ID
)

// Add stores a note. Validate and shape data here, at write time.
func Add(cur realm, text string) string {
	text = strings.TrimSpace(text)
	if text == "" || len(text) > 280 {
		panic("text must be 1 to 280 bytes")
	}
	id := ids.Next().String()
	notes.Set(id, &note{author: cur.Previous().Address(), text: text})
	return id
}

// Render routes "", "?page=N" and "note/<id>".
func Render(path string) string {
	route, rawQuery, _ := strings.Cut(path, "?")
	query, _ := url.ParseQuery(rawQuery)
	parts := strings.Split(route, "/")
	switch {
	case route == "":
		return renderList(query.Get("page"))
	case len(parts) == 2 && parts[0] == "note":
		return renderNote(parts[1])
	}
	return "# Not found" + nl + nl + "[Back](" + base + ")"
}

func renderList(pageArg string) string {
	page, err := strconv.Atoi(pageArg)
	if err != nil || page < 1 {
		page = 1
	}
	out := "# Notes" + nl + nl +
		"[Write a note](" + txlink.Realm(pkgPath).Call("Add") + ")" + nl + nl
	// Newest first, one page only: cost does not grow with the tree.
	notes.ReverseIterateByOffset((page-1)*pageSize, pageSize, func(id string, v any) bool {
		n := v.(*note)
		out += ufmt.Sprintf("- [%s](%s:note/%s)", sanitize.InlineText(short(n.text)), base, id) + nl
		return false
	})
	out += nl
	if page > 1 {
		out += ufmt.Sprintf("[Newer](%s?page=%d) ", base, page-1)
	}
	if page*pageSize < notes.Size() {
		out += ufmt.Sprintf("[Older](%s?page=%d)", base, page+1)
	}
	return out
}

func renderNote(id string) string {
	v := notes.Get(id)
	if v == nil {
		return "# Not found"
	}
	n := v.(*note)
	return "# Note " + sanitize.InlineText(id) + nl + nl +
		"By " + n.author.String() + nl + nl +
		sanitize.Block(n.text) + nl + nl +
		"[All notes](" + base + ")"
}

func short(s string) string {
	if len(s) > 40 {
		return s[:40] + "..."
	}
	return s
}
```

Notes on the example:

- `seqid` IDs as strings sort in creation order, so the tree is already ordered by time and needs no sort in `Render`.
- The callback returns `false` to keep going; `true` stops the walk.
- `notes.Size()` is stored in the tree, so the Older link costs nothing.
- `nl` is a newline written as a raw string; the usual escaped newline works the same.

## Routing with mux

`gno.land/p/nt/mux/v0` matches patterns with `{name}` parts and `*`, and parses the query for you. Unmatched paths get `404`.

```go
package muxdemo

import (
	"gno.land/p/nt/markdown/sanitize/v0"
	"gno.land/p/nt/mux/v0"
)

var router = mux.NewRouter()

func init() {
	router.HandleFunc("", func(res *mux.ResponseWriter, req *mux.Request) {
		res.Write("# Home, sort=" + sanitize.InlineText(req.Query.Get("sort")))
	})
	router.HandleFunc("user/{name}", func(res *mux.ResponseWriter, req *mux.Request) {
		res.Write("# User " + sanitize.InlineText(req.GetVar("name")))
	})
}

func Render(path string) string { return router.Render(path) }
```

`Render("?sort=new")` returns `# Home, sort=new`; `Render("user/bob")` returns `# User bob`.

See also: [[gnoweb-tags]] · [[realm-security]] · [[testing-realms]] · [[storing-data]]
