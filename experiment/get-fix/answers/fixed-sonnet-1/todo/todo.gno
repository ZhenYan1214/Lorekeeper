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

var (
	items  avl.Tree // id string (zero-padded) -> *item
	nextID = 1
)

func key(id int) string {
	s := strconv.Itoa(id)
	for len(s) < 12 {
		s = "0" + s
	}
	return s
}

// Add adds a to-do item owned by the caller and returns its id.
func Add(cur realm, text string) int {
	if text == "" {
		panic("text must not be empty")
	}
	id := nextID
	nextID++
	items.Set(key(id), &item{id: id, owner: cur.Previous().Address(), text: text})
	return id
}

// Complete marks the item done; only its owner may do so.
func Complete(cur realm, id int) {
	v := items.Get(key(id))
	if v == nil {
		panic("todo not found")
	}
	it := v.(*item)
	if it.owner != cur.Previous().Address() {
		panic("not the owner")
	}
	it.done = true
}

// Render shows the count for "" and an address's items for an address path.
func Render(path string) string {
	if path == "" {
		return strconv.Itoa(items.Size()) + " todos"
	}
	addr := address(path)
	out := ""
	items.Iterate("", "", func(_ string, v any) bool {
		it := v.(*item)
		if it.owner == addr {
			mark := "[ ]"
			if it.done {
				mark = "[x]"
			}
			out += "- " + mark + " " + it.text + "\n"
		}
		return false
	})
	return out
}
