package guestbook

import (
	"strings"

	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/seqid/v0"
)

type entry struct {
	Msg    string
	Author address
}

var (
	entries avl.Tree
	ids     seqid.ID
)

func Sign(cur realm, msg string) {
	if msg == "" || len(msg) > 140 {
		panic("message must be 1 to 140 bytes")
	}
	entries.Set(ids.Next().String(), &entry{msg, cur.Previous().Address()})
}

func Count() int { return entries.Size() }

func Render(path string) string {
	var sb strings.Builder
	entries.ReverseIterate("", "", func(k string, v any) bool {
		e := v.(*entry)
		sb.WriteString("- " + e.Msg + " — " + e.Author.String() + "\n")
		return false
	})
	return sb.String()
}
