package todo

import (
	"strconv"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/markdown/sanitize/v0"
)

type item struct {
	id    int
	owner address
	text  string
	done  bool
}

var (
	// items maps idKey(id) to *item. Zero-padded keys keep the tree
	// in id order, which is the order items were added.
	items  avl.Tree
	lastID int
)

// Add adds a to-do item owned by the caller and returns its id.
// Ids are shared by everyone and start at 1. Panics if text is empty.
func Add(cur realm, text string) int {
	if text == "" {
		panic("empty todo text")
	}
	lastID++
	id := lastID
	items.Set(idKey(id), &item{
		id:    id,
		owner: cur.Previous().Address(),
		text:  text,
	})
	return id
}

// Complete marks the item with the given id as done. Panics if the id
// does not exist or the caller does not own the item.
func Complete(cur realm, id int) {
	key := idKey(id)
	if !items.Has(key) {
		panic("no such todo")
	}
	it := items.Get(key).(*item)
	if it.owner != cur.Previous().Address() {
		panic("not your todo")
	}
	it.done = true
}

// Render shows the total number of items for the empty path, or the
// items owned by the address given as path.
func Render(path string) string {
	if path == "" {
		return strconv.Itoa(items.Size()) + " todos"
	}

	owner := address(path)
	if !owner.IsValid() {
		return "> [!WARNING]\n> Not a valid address."
	}

	out := ""
	items.Iterate("", "", func(_ string, v any) bool {
		it := v.(*item)
		if it.owner != owner {
			return false
		}
		box := " "
		if it.done {
			box = "x"
		}
		out += "- [" + box + "] " + sanitize.InlineText(it.text) + "\n"
		return false
	})
	if out == "" {
		return "No todos for this address."
	}
	return out
}

func idKey(id int) string {
	s := strconv.Itoa(id)
	for len(s) < 20 {
		s = "0" + s
	}
	return s
}
