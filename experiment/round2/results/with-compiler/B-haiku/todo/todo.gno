package todo

import "strconv"

type item struct {
	owner address
	text  string
	done  bool
}

// items holds every to-do item; the id of an item is its index plus one.
var items []*item

// Add adds a to-do item owned by the caller and returns its id.
func Add(cur realm, text string) int {
	if text == "" {
		panic("empty todo text")
	}
	items = append(items, &item{owner: cur.Previous().Address(), text: text})
	return len(items)
}

// Complete marks the item with the given id as done.
func Complete(cur realm, id int) {
	if id < 1 || id > len(items) {
		panic("no such todo id")
	}
	it := items[id-1]
	if it.owner != cur.Previous().Address() {
		panic("only the owner can complete this todo")
	}
	it.done = true
}

// Render shows the total item count for "", or the items of the address in path.
func Render(path string) string {
	if path == "" {
		return strconv.Itoa(len(items)) + " todos"
	}
	out := ""
	for _, it := range items {
		if it.owner.String() != path {
			continue
		}
		mark := " "
		if it.done {
			mark = "x"
		}
		out += "- [" + mark + "] " + it.text + "\n"
	}
	return out
}
