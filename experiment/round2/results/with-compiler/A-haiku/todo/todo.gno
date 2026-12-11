package todo

import (
	"std"
	"strconv"
)

type item struct {
	id    int
	owner std.Address
	text  string
	done  bool
}

var (
	items  []*item
	nextID = 1
)

// Add creates a to-do item owned by the caller and returns its id.
func Add(cur realm, text string) int {
	if text == "" {
		panic("empty text")
	}
	it := &item{id: nextID, owner: std.GetOrigCaller(), text: text}
	items = append(items, it)
	nextID++
	return it.id
}

// Complete marks the item with the given id as done.
func Complete(cur realm, id int) {
	caller := std.GetOrigCaller()
	for _, it := range items {
		if it.id == id {
			if it.owner != caller {
				panic("not the owner")
			}
			it.done = true
			return
		}
	}
	panic("no such item")
}

// Render shows the total count for "", or the owner's items for an address.
func Render(path string) string {
	if path == "" {
		return strconv.Itoa(len(items)) + " todos"
	}
	owner := std.Address(path)
	out := ""
	for _, it := range items {
		if it.owner != owner {
			continue
		}
		mark := " "
		if it.done {
			mark = "x"
		}
		if out != "" {
			out += "\n"
		}
		out += "- [" + mark + "] " + it.text
	}
	return out
}
