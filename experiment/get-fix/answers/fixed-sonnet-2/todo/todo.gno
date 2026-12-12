package todo

import (
	"strconv"
	"strings"

	"gno.land/p/nt/avl/v0"
)

type item struct {
	owner address
	text  string
	done  bool
}

var (
	items   []*item   // id-1 -> item
	byOwner avl.Tree // address string -> []int ids
)

// Add adds a to-do item owned by the caller and returns its id (starting at 1).
func Add(cur realm, text string) int {
	if text == "" {
		panic("text must not be empty")
	}
	caller := cur.Previous().Address()
	items = append(items, &item{owner: caller, text: text})
	id := len(items)
	ids, _ := byOwner.Get(caller.String()).([]int)
	byOwner.Set(caller.String(), append(ids, id))
	return id
}

// Complete marks the caller's item as done.
func Complete(cur realm, id int) {
	if id < 1 || id > len(items) {
		panic("no such todo")
	}
	it := items[id-1]
	if it.owner != cur.Previous().Address() {
		panic("not the owner")
	}
	it.done = true
}

// Render shows the total count for "" or the items of an address path.
func Render(path string) string {
	if path == "" {
		return strconv.Itoa(len(items)) + " todos"
	}
	ids, _ := byOwner.Get(path).([]int)
	var sb strings.Builder
	for _, id := range ids {
		it := items[id-1]
		if it.done {
			sb.WriteString("- [x] ")
		} else {
			sb.WriteString("- [ ] ")
		}
		sb.WriteString(it.text)
		sb.WriteString("\n")
	}
	return sb.String()
}
