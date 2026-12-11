package guestbook

import (
	"strings"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/markdown/sanitize/v0"
	"gno.land/p/nt/seqid/v0"
	"gno.land/p/nt/ufmt/v0"
)

const (
	maxMsgLen   = 140
	maxRendered = 50 // Render shows at most this many newest entries
)

type entry struct {
	Author address
	Msg    string
}

var (
	lastID  seqid.ID
	entries avl.Tree // seqid string -> *entry, oldest first
)

// Sign stores a message with the direct caller's address.
func Sign(cur realm, msg string) {
	if msg == "" {
		panic("message must not be empty")
	}
	if len(msg) > maxMsgLen {
		panic("message must be at most 140 bytes")
	}
	id := lastID.Next().String()
	entries.Set(id, &entry{Author: cur.Previous().Address(), Msg: msg})
}

// Count returns the number of entries.
func Count() int {
	return entries.Size()
}

// Render lists the newest entries first, one per line.
func Render(path string) string {
	out := "# Guestbook\n\n"
	entries.ReverseIterateByOffset(0, maxRendered, func(_ string, v any) bool {
		e := v.(*entry)
		// Keep each entry on one line; the leading "- " stops any
		// user text from starting a line with a gno-form tag.
		msg := strings.ReplaceAll(e.Msg, "\n", " ")
		msg = strings.ReplaceAll(msg, "\r", " ")
		out += ufmt.Sprintf("- %s by %s\n", sanitize.InlineText(msg), e.Author.String())
		return false
	})
	return out
}
