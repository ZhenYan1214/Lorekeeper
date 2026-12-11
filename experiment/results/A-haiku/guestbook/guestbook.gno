package guestbook

import (
	"std"
	"strconv"

	"gno.land/p/demo/avl"
)

const maxMsgLen = 140

type entry struct {
	id     int
	msg    string
	author std.Address
}

var (
	entries avl.Tree // key: zero-padded id, value: *entry
	nextID  int
)

// padKey zero-pads the id so that lexicographic order equals numeric order.
func padKey(id int) string {
	s := strconv.Itoa(id)
	for len(s) < 20 {
		s = "0" + s
	}
	return s
}

// Sign stores a message with the signer's address.
func Sign(msg string) {
	if len(msg) == 0 {
		panic("message must not be empty")
	}
	if len(msg) > maxMsgLen {
		panic("message must be at most 140 bytes")
	}
	nextID++
	e := &entry{id: nextID, msg: msg, author: std.OriginCaller()}
	entries.Set(padKey(nextID), e)
}

// Count returns the number of entries.
func Count() int {
	return entries.Size()
}

// Render lists entries newest first, one per line.
func Render(path string) string {
	out := ""
	entries.ReverseIterate("", "", func(key string, value interface{}) bool {
		e := value.(*entry)
		out += e.msg + " - " + e.author.String() + "\n"
		return false
	})
	if out == "" {
		return "No entries yet.\n"
	}
	return out
}
