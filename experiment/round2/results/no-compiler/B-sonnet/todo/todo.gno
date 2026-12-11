package todo

import (
	"strconv"

)

type item struct {
	owner address
	text  string
	done  bool
}

var items []*item // id = index+1

func Add(cur realm, text string) int {
	if text == "" {
		panic("empty text")
	}
	items = append(items, &item{owner: cur.Previous().Address(), text: text})
	return len(items)
}

func Complete(cur realm, id int) {
	if id < 1 || id > len(items) {
		panic("no such item")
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
	out := ""
	for _, it := range items {
		if it.owner.String() != path {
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
