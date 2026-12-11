package todo

import (
	"strconv"
	"strings"

	"gno.land/p/nt/avl/v0"
)

type item struct {
	id    int
	owner address
	text  string
	done  bool
}

var (
	items  avl.Tree // id (zero-padded) -> *item
	byUser avl.Tree // address string -> []int
	nextID int
)

func key(id int) string {
	s := strconv.Itoa(id)
	return strings.Repeat("0", 10-len(s)) + s
}

func Add(cur realm, text string) int {
	if text == "" {
		panic("empty text")
	}
	who := cur.Previous().Address()
	nextID++
	items.Set(key(nextID), &item{id: nextID, owner: who, text: text})
	ids, _ := byUser.Get(who.String()).([]int)
	byUser.Set(who.String(), append(ids, nextID))
	return nextID
}

func Complete(cur realm, id int) {
	v := items.Get(key(id))
	if v == nil {
		panic("no such todo")
	}
	it := v.(*item)
	if it.owner != cur.Previous().Address() {
		panic("not yours")
	}
	it.done = true
}

func Render(path string) string {
	if path == "" {
		return strconv.Itoa(items.Size()) + " todos"
	}
	ids, _ := byUser.Get(path).([]int)
	var sb strings.Builder
	for _, id := range ids {
		it := items.Get(key(id)).(*item)
		box := "[ ]"
		if it.done {
			box = "[x]"
		}
		sb.WriteString("- " + box + " " + it.text + "\n")
	}
	return sb.String()
}
