package guestbook

import (
	"strings"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/seqid/v0"
)

type Entry struct {
	Author  address
	Message string
}

var (
	lastID  seqid.ID
	entries avl.Tree // seqid string -> *Entry
)

// Sign stores a message with the direct caller's address.
func Sign(cur realm, msg string) {
	if msg == "" || len(msg) > 140 {
		panic("message must be 1 to 140 bytes")
	}
	e := &Entry{Author: cur.Previous().Address(), Message: msg}
	entries.Set(lastID.Next().String(), e)
}

// Count returns the number of entries.
func Count() int { return entries.Size() }

func Render(path string) string {
	var sb strings.Builder
	sb.WriteString("# Guestbook\n\n")
	entries.ReverseIterate("", "", func(_ string, v any) bool {
		e := v.(*Entry)
		sb.WriteString(e.Message + " - " + e.Author.String() + "\n\n")
		return false
	})
	return sb.String()
}
