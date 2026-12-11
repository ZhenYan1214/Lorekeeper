package todo

import (
	"strconv"

	"chain/runtime"
)

type item struct {
	text string
	done bool
	id   int
}

var (
	items  []*item
	owners = map[address][]*item{}
	byID   = map[int]address{}
)

func Add(cur realm, text string) int {
	if text == "" {
		panic("empty text")
	}
	caller := runtime.PreviousRealm().Address()
	id := len(items) + 1
	it := &item{text: text, id: id}
	items = append(items, it)
	owners[caller] = append(owners[caller], it)
	byID[id] = caller
	return id
}

func Complete(cur realm, id int) {
	if id < 1 || id > len(items) {
		panic("no such id")
	}
	caller := runtime.PreviousRealm().Address()
	if byID[id] != caller {
		panic("not owner")
	}
	items[id-1].done = true
}

func Render(path string) string {
	if path == "" {
		return strconv.Itoa(len(items)) + " todos"
	}
	out := ""
	for i, it := range owners[address(path)] {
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
