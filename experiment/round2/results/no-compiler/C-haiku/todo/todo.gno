package todo

import (
	"strconv"
)

type item struct {
	id    int
	owner address
	text  string
	done  bool
}

var items []*item // index i holds the item with id i+1

// Add adds a to-do item owned by the caller and returns its id.
func Add(cur realm, text string) int {
	if text == "" {
		panic("empty text")
	}
	owner := cur.Previous().Address()
	id := len(items) + 1
	items = append(items, &item{id: id, owner: owner, text: text})
	return id
}

// Complete marks the item with the given id as done.
func Complete(cur realm, id int) {
	if id < 1 || id > len(items) {
		panic("no such item")
	}
	it := items[id-1]
	if it.owner != cur.Previous().Address() {
		panic("not your item")
	}
	it.done = true
}

// Render shows the total for "", or the items of an address.
func Render(path string) string {
	if path == "" {
		return strconv.Itoa(len(items)) + " todos"
	}
	who := address(path)
	out := ""
	for _, it := range items {
		if it.owner != who {
			continue
		}
		if it.done {
			out += "- [x] " + it.text + "\n"
		} else {
			out += "- [ ] " + it.text + "\n"
		}
	}
	return out
}
