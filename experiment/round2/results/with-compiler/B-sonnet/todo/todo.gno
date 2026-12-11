package todo

import (
	"strconv"

	"gno.land/p/nt/avl/v0"
)

type item struct {
	owner address
	text  string
	done  bool
}

var (
	items  []*item
	byUser avl.Tree // address string -> []int (indices)
)

func Add(cur realm, text string) int {
	if text == "" {
		panic("empty text")
	}
	caller := cur.Previous().Address()
	items = append(items, &item{owner: caller, text: text})
	id := len(items)
	var ids []int
	if v := byUser.Get(caller.String()); v != nil {
		ids = v.([]int)
	}
	ids = append(ids, id)
	byUser.Set(caller.String(), ids)
	return id
}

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

func Render(path string) string {
	if path == "" {
		return strconv.Itoa(len(items)) + " todos"
	}
	v := byUser.Get(path)
	if v == nil {
		return ""
	}
	out := ""
	for _, id := range v.([]int) {
		it := items[id-1]
		if it.done {
			out += "- [x] " + it.text + "\n"
		} else {
			out += "- [ ] " + it.text + "\n"
		}
	}
	return out
}
