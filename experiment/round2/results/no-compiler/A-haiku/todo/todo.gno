package todo

import (
	"chain/runtime"
	"strconv"
	"strings"
)

type item struct {
	id    int
	owner address
	text  string
	done  bool
}

var (
	items  []*item
	nextID = 1
)

// Add creates a to-do item owned by the caller and returns its id.
func Add(text string) int {
	if text == "" {
		panic("empty text")
	}
	id := nextID
	nextID++
	items = append(items, &item{id: id, owner: runtime.OriginCaller(), text: text})
	return id
}

// Complete marks an item done. Only its owner may do this.
func Complete(id int) {
	caller := runtime.OriginCaller()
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

// Render shows the total for "", or the owner's items for an address path.
func Render(path string) string {
	if path == "" {
		return strconv.Itoa(len(items)) + " todos"
	}
	lines := []string{}
	for _, it := range items {
		if string(it.owner) != path {
			continue
		}
		box := "[ ]"
		if it.done {
			box = "[x]"
		}
		lines = append(lines, "- "+box+" "+it.text)
	}
	return strings.Join(lines, "\n")
}
