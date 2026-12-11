package guestbook

import (
	"strconv"
	"strings"

	"chain/runtime"

	"gno.land/p/nt/avl"
)

type entry struct {
	msg    string
	author address
}

var (
	entries avl.Tree
	size    int
)

func padKey(n int) string {
	s := strconv.Itoa(n)
	for len(s) < 10 {
		s = "0" + s
	}
	return s
}

// Sign stores a message with the signer's address.
func Sign(cur realm, msg string) {
	if len(msg) == 0 {
		panic("message must not be empty")
	}
	if len(msg) > 140 {
		panic("message too long (max 140 bytes)")
	}
	author := runtime.PreviousRealm().Address()
	entries.Set(padKey(size), &entry{msg: msg, author: author})
	size++
}

// Count returns the number of entries.
func Count() int {
	return entries.Size()
}

func Render(path string) string {
	var sb strings.Builder
	entries.ReverseIterate("", "", func(key string, value any) bool {
		e := value.(*entry)
		sb.WriteString(e.msg + " - " + e.author.String() + "\n")
		return false
	})
	return sb.String()
}
