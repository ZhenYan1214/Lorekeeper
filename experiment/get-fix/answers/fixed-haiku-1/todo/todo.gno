package todo

import (
	"strconv"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/markdown/sanitize/v0"
)

// Item is one to-do entry.
type Item struct {
	ID    int
	Owner address
	Text  string
	Done  bool
}

// ownerItems holds the ids of one owner's items, in the order they were added.
type ownerItems struct {
	ids []int
}

var (
	nextID int = 1
	// items maps the id (as string) to *Item.
	items avl.Tree
	// owners maps an owner address (as string) to *ownerItems.
	owners avl.Tree
)

// Add adds a to-do item owned by the caller and returns its id.
func Add(cur realm, text string) int {
	if text == "" {
		panic("text must not be empty")
	}
	owner := cur.Previous().Address()
	id := nextID
	nextID++

	items.Set(strconv.Itoa(id), &Item{ID: id, Owner: owner, Text: text})

	key := owner.String()
	var list *ownerItems
	if v := owners.Get(key); v != nil {
		list = v.(*ownerItems)
	} else {
		list = &ownerItems{}
		owners.Set(key, list)
	}
	list.ids = append(list.ids, id)
	return id
}

// Complete marks the item with the given id as done. Only its owner may do so.
func Complete(cur realm, id int) {
	v := items.Get(strconv.Itoa(id))
	if v == nil {
		panic("no such item")
	}
	item := v.(*Item)
	if item.Owner != cur.Previous().Address() {
		panic("only the owner can complete this item")
	}
	item.Done = true
}

// Render shows the total number of items for "", or the items of the
// address given as path.
func Render(path string) string {
	if path == "" {
		return strconv.Itoa(items.Size()) + " todos"
	}

	addr := address(path)
	if !addr.IsValid() {
		return "> [!WARNING]\n> Path not found"
	}

	v := owners.Get(addr.String())
	if v == nil {
		return "No todos for this address."
	}

	out := ""
	for _, id := range v.(*ownerItems).ids {
		item := items.Get(strconv.Itoa(id)).(*Item)
		box := "[ ]"
		if item.Done {
			box = "[x]"
		}
		out += "- " + box + " " + sanitize.InlineText(item.Text) + "\n"
	}
	return out
}
