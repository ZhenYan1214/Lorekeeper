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

var items []*item // id = index + 1

// Add adds a to-do item owned by the caller and returns its id.
func Add(cur realm, text string) int {
	if text == "" {
		panic("text must not be empty")
	}
	items = append(items, &item{owner: cur.Previous().Address(), text: text})
	return len(items)
}

// Complete marks the item done. Only the owner may complete it.
func Complete(cur realm, id int) {
	if id < 1 || id > len(items) {
		panic("todo not found")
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
	addr := address(path)
	if !addr.IsValid() {
		return "invalid address"
	}
	var sb strings.Builder
	for _, it := range items {
		if it.owner != addr {
			continue
		}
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
