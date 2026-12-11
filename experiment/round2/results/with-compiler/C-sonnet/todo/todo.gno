package todo

import (
	"strconv"
	"strings"
)

type item struct {
	owner address
	text  string
	done  bool
}

var items []*item

func Add(cur realm, text string) int {
	if text == "" {
		panic("empty text")
	}
	items = append(items, &item{owner: cur.Previous().Address(), text: text})
	return len(items)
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
	var sb strings.Builder
	for _, it := range items {
		if it.owner.String() != path {
			continue
		}
		if it.done {
			sb.WriteString("- [x] " + it.text + "\n")
		} else {
			sb.WriteString("- [ ] " + it.text + "\n")
		}
	}
	return sb.String()
}
