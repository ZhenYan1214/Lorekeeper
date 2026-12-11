package todo

import (
	"strconv"

	"gno.land/p/nt/avl/v0"
)

type item struct {
	id    int
	owner address
	text  string
	done  bool
}

// items[i] has id i+1; ids are global and start at 1.
var items []*item

// byOwner: owner address string -> []int of item ids, in the order added.
var byOwner avl.Tree

// Add adds a to-do item owned by the caller and returns its id.
func Add(cur realm, text string) int {
	if text == "" {
		panic("empty text")
	}
	owner := cur.Previous().Address()
	id := len(items) + 1
	items = append(items, &item{id: id, owner: owner, text: text})

	key := owner.String()
	ids, _ := byOwner.Get(key).([]int)
	ids = append(ids, id)
	byOwner.Set(key, ids)
	return id
}

// Complete marks item id as done. Only its owner may do this.
func Complete(cur realm, id int) {
	if id < 1 || id > len(items) {
		panic("no such id")
	}
	it := items[id-1]
	if it.owner != cur.Previous().Address() {
		panic("not your item")
	}
	it.done = true
}

// Render shows the total count for "", or the items of an address.
func Render(path string) string {
	if path == "" {
		return strconv.Itoa(len(items)) + " todos"
	}
	ids, _ := byOwner.Get(path).([]int)
	out := ""
	for i, id := range ids {
		it := items[id-1]
		if i > 0 {
			out += "\n"
		}
		if it.done {
			out += "- [x] " + it.text
		} else {
			out += "- [ ] " + it.text
		}
	}
	return out
}
