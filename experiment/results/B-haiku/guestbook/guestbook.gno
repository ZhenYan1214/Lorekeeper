package guestbook

import (
	"strconv"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/markdown/sanitize/v0"
)

type entry struct {
	msg    string
	author address
}

var (
	entries avl.Tree // key: zero-padded sequence number, value: *entry
	nextID  int
)

// Sign stores a message (1 to 140 bytes) under the signer's address.
func Sign(cur realm, msg string) {
	if len(msg) == 0 {
		panic("message is empty")
	}
	if len(msg) > 140 {
		panic("message longer than 140 bytes")
	}
	nextID++
	entries.Set(idKey(nextID), &entry{msg: msg, author: cur.Previous().Address()})
}

// Count returns the number of entries.
func Count() int {
	return nextID
}

// Render lists the entries, newest first.
func Render(path string) string {
	var list []*entry
	entries.Iterate("", "", func(_ string, v any) bool {
		list = append(list, v.(*entry))
		return false
	})

	out := "# Guestbook\n\n"
	if len(list) == 0 {
		return out + "No entries yet.\n"
	}
	for i := len(list) - 1; i >= 0; i-- {
		e := list[i]
		out += "- " + sanitize.InlineText(e.msg) + " (by " + sanitize.InlineText(e.author.String()) + ")\n"
	}
	return out
}

// idKey zero-pads the sequence number so AVL order matches insertion order.
func idKey(id int) string {
	s := strconv.Itoa(id)
	for len(s) < 20 {
		s = "0" + s
	}
	return s
}
