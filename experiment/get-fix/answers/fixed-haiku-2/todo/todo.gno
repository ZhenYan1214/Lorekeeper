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
	nextID  = 1
	items   avl.Tree // strconv.Itoa(id) -> *item
	byOwner avl.Tree // owner.String() -> []int, ids in the order they were added
)

func idsOf(owner address) []int {
	if ids, ok := byOwner.Get(owner.String()).([]int); ok {
		return ids
	}
	return nil
}

// Add adds a to-do item owned by the caller and returns its id.
func Add(cur realm, text string) int {
	if text == "" {
		panic("text must not be empty")
	}
	owner := cur.Previous().Address()
	id := nextID
	nextID++

	items.Set(strconv.Itoa(id), &item{id: id, owner: owner, text: text})
	ids := append(idsOf(owner), id)
	byOwner.Set(owner.String(), ids)
	return id
}

// Complete marks the item with the given id as done. Only its owner may do this.
func Complete(cur realm, id int) {
	it, ok := items.Get(strconv.Itoa(id)).(*item)
	if !ok {
		panic("no such item")
	}
	if it.owner != cur.Previous().Address() {
		panic("not the owner of this item")
	}
	it.done = true
}

// Render shows the total number of items at "", or the items of the
// address given as path.
func Render(path string) string {
	if path == "" {
		return strconv.Itoa(items.Size()) + " todos"
	}

	owner := address(path)
	if !owner.IsValid() {
		return "Not a valid address."
	}
	ids := idsOf(owner)
	if len(ids) == 0 {
		return "No todos for this address."
	}

	out := ""
	for i, id := range ids {
		it, ok := items.Get(strconv.Itoa(id)).(*item)
		if !ok {
			continue
		}
		if i > 0 {
			out += "\n"
		}
		mark := " "
		if it.done {
			mark = "x"
		}
		out += "- [" + mark + "] " + sanitize.InlineText(it.text)
	}
	return out
}
