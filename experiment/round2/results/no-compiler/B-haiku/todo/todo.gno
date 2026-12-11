package todo

import "strconv"

type item struct {
	owner address
	text  string
	done  bool
}

// items is indexed by id-1; ids are shared by everyone and start at 1.
var items []item

// Add adds a to-do item owned by the caller and returns its id.
func Add(cur realm, text string) int {
	if text == "" {
		panic("empty text")
	}
	items = append(items, item{owner: cur.Previous().Address(), text: text})
	return len(items)
}

// Complete marks item id as done. Only its owner may do this.
func Complete(cur realm, id int) {
	if id < 1 || id > len(items) {
		panic("no such todo")
	}
	if items[id-1].owner != cur.Previous().Address() {
		panic("not the owner")
	}
	items[id-1].done = true
}

// Render shows the total for "", or the owner's items for an address path.
func Render(path string) string {
	if path == "" {
		return strconv.Itoa(len(items)) + " todos"
	}
	owner := address(path)
	out := ""
	for _, it := range items {
		if it.owner != owner {
			continue
		}
		box := "[ ]"
		if it.done {
			box = "[x]"
		}
		if out != "" {
			out += "\n"
		}
		out += "- " + box + " " + it.text
	}
	return out
}
