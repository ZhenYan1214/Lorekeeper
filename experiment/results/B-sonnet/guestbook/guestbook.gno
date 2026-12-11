package guestbook

import (
	"strconv"
	"strings"

	"gno.land/p/nt/avl/v0"
)

type entry struct {
	msg    string
	author address
}

var entries avl.Tree // key: zero-padded sequence number -> entry

func key(n int) string {
	s := strconv.Itoa(n)
	return strings.Repeat("0", 12-len(s)) + s
}

// Sign stores a message (1..140 bytes) with the signer's address.
func Sign(cur realm, msg string) {
	if len(msg) == 0 {
		panic("message is empty")
	}
	if len(msg) > 140 {
		panic("message longer than 140 bytes")
	}
	entries.Set(key(entries.Size()), entry{msg: msg, author: cur.Previous().Address()})
}

// Count returns the number of entries.
func Count() int {
	return entries.Size()
}

// Render lists entries newest first.
func Render(path string) string {
	out := "# Guestbook\n\n"
	entries.ReverseIterate("", "", func(k string, v any) bool {
		e := v.(entry)
		out += "- " + e.msg + " — " + e.author.String() + "\n"
		return false
	})
	return out
}
