package lorekeeper

import (
	"chain"
	"chain/runtime"
	"strconv"
	"strings"

	"gno.land/p/nt/avl/v0"
)

// Reviews: readers vouch for or flag the current revision of a page.
//
// Wiki text goes stale, and Gno changes fast. Check says "I verified this
// revision and it is still accurate"; Flag says "this revision is outdated
// or wrong", with a reason. Both belong to one revision: the next edit starts
// with a clean slate, so a fix clears the warnings it answers. The counts are
// shown on the page, on the home page and in the _llms index, so people and
// AI tools can tell a checked page from a stale one.

const (
	// MaxReviews caps the reviews kept per revision.
	MaxReviews = 30

	EventPageReviewed = "PageReviewed"
)

// Review is one reader's verdict on a revision.
type Review struct {
	Author address
	Height int64
	Flag   bool // true: outdated or wrong; false: checked
	Note   string
}

// flagged holds the pages whose current revision has at least one flag.
var flagged = avl.NewTree() // slug -> true

// Check records that the caller verified the current revision of slug and
// found it accurate. note is optional, for example "compiled with gno
// v1.8.1". Returns the revision number checked.
func Check(cur realm, slug, note string) int {
	return review(cur.Previous().Address(), slug, false, note)
}

// Flag reports the current revision of slug as outdated or wrong. reason is
// required: say what is wrong so the next editor can fix it. Returns the
// revision number flagged.
func Flag(cur realm, slug, reason string) int {
	return review(cur.Previous().Address(), slug, true, reason)
}

func review(caller address, slug string, isFlag bool, note string) int {
	p := mustPage(slug)
	r := p.Current()
	n := len(p.Revs)
	if caller == r.Author {
		panic("you wrote r" + strconv.Itoa(n) + "; ask someone else to review it")
	}
	note = strings.TrimSpace(strings.ReplaceAll(note, "\n", " "))
	if len(note) > MaxSummary {
		panic("note exceeds " + strconv.Itoa(MaxSummary) + " bytes")
	}
	if isFlag && note == "" {
		panic("say what is outdated or wrong, so the next editor can fix it")
	}

	idx := -1
	for i, rv := range r.Reviews {
		if rv.Author == caller {
			idx = i
			break
		}
	}
	if idx >= 0 && r.Reviews[idx].Flag == isFlag && r.Reviews[idx].Note == note {
		panic("you already " + verdictWord(isFlag) + " r" + strconv.Itoa(n))
	}
	if idx < 0 && len(r.Reviews) >= MaxReviews {
		panic("r" + strconv.Itoa(n) + " already has " + strconv.Itoa(MaxReviews) + " reviews")
	}
	checkRate(caller)

	rv := &Review{Author: caller, Height: runtime.ChainHeight(), Flag: isFlag, Note: note}
	if idx >= 0 {
		r.Reviews[idx] = rv // a reader may change their mind
	} else {
		r.Reviews = append(r.Reviews, rv)
	}
	if _, flags := countReviews(r); flags > 0 {
		flagged.Set(slug, true)
	} else {
		flagged.Remove(slug)
	}
	chain.Emit(EventPageReviewed, "slug", slug, "rev", strconv.Itoa(n), "verdict", verdictWord(isFlag), "author", caller.String())
	return n
}

func verdictWord(isFlag bool) string {
	if isFlag {
		return "flagged"
	}
	return "checked"
}

func countReviews(r *Revision) (checks, flags int) {
	for _, rv := range r.Reviews {
		if rv.Flag {
			flags++
		} else {
			checks++
		}
	}
	return
}

// Status returns the current revision of slug and how many readers checked
// and flagged it. rev is 0 if the page does not exist.
func Status(slug string) (rev, checks, flags int) {
	p := getPage(slug)
	if p == nil {
		return 0, 0, 0
	}
	checks, flags = countReviews(p.Current())
	return len(p.Revs), checks, flags
}

// Flagged returns the pages whose current revision is flagged, sorted, at
// most max of them (0 means no cap).
func Flagged(max int) []string {
	var out []string
	flagged.Iterate("", "", func(k string, _ any) bool {
		out = append(out, k)
		return max > 0 && len(out) >= max
	})
	return out
}

// stableScan bounds how many revisions StableRev looks back through, so a
// page with a long unreviewed tail cannot push a Render past its gas cap.
const stableScan = 50

// trustedReviewer reports whether addr can vouch for a revision of p: the
// admin, or the namespace owner who claimed a package docs page.
func trustedReviewer(p *PageData, addr address) bool {
	return addr == admin || (p.Maintainer != "" && addr == p.Maintainer)
}

// vouched reports whether r was written or checked by a trusted reviewer of
// p, and no reader has flagged it.
func vouched(p *PageData, r *Revision) bool {
	if _, flags := countReviews(r); flags > 0 {
		return false
	}
	if trustedReviewer(p, r.Author) {
		return true
	}
	for _, rv := range r.Reviews {
		if !rv.Flag && trustedReviewer(p, rv.Author) {
			return true
		}
	}
	return false
}

// StableRev returns the latest revision of slug that the admin or the page's
// maintainer wrote or checked and that no reader has flagged, or 0 if there
// is none among the last 50 revisions.
//
// Anyone can edit a page, so its current revision may be an edit no trusted
// reader has seen yet. An agent that acts on a page, for example by running
// its code, should read <slug>/stable/raw: that is this revision.
func StableRev(slug string) int {
	p := getPage(slug)
	if p == nil {
		return 0
	}
	for n := len(p.Revs); n >= 1 && n > len(p.Revs)-stableScan; n-- {
		if vouched(p, p.Revs[n-1]) {
			return n
		}
	}
	return 0
}
