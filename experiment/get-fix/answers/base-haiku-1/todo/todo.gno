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
	// items[i] holds the item whose id is i+1. Ids are shared by everyone.
	items []*item

	// byOwner maps an owner address (as string) to the []int of ids
	// that owner added, in the order they were added.
	byOwner avl.Tree
)

// Add adds a to-do item owned by the caller and returns its id.
func Add(cur realm, text string) int {
	if text == "" {
		panic("todo: empty text")
	}
	owner := cur.Previous().Address()
	id := len(items) + 1
	items = append(items, &item{id: id, owner: owner, text: text})

	key := owner.String()
	var ids []int
	if v, ok := byOwner.Get(key); ok {
		ids = v.([]int)
	}
	byOwner.Set(key, append(ids, id))
	return id
}

// Complete marks the item with the given id as done.
// Panics if the id does not exist or the caller does not own it.
func Complete(cur realm, id int) {
	if id < 1 || id > len(items) {
		panic("todo: no such item")
	}
	it := items[id-1]
	if it.owner != cur.Previous().Address() {
		panic("todo: caller does not own this item")
	}
	it.done = true
}

// Render shows the total item count for the empty path, or the items of
// the address given as path, in the order they were added.
func Render(path string) string {
	if path == "" {
		return strconv.Itoa(len(items)) + " todos"
	}

	owner := address(path)
	if !owner.IsValid() {
		return "Not an address."
	}
	v, ok := byOwner.Get(owner.String())
	if !ok {
		return "No todos."
	}

	out := ""
	for _, id := range v.([]int) {
		it := items[id-1]
		mark := " "
		if it.done {
			mark = "x"
		}
		if out != "" {
			out += "\n"
		}
		out += "- [" + mark + "] " + sanitize.InlineText(it.text)
	}
	return out
}
