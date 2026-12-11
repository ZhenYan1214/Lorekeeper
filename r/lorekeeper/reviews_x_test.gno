package lorekeeper_test

import (
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/nym-zhenyan030/lorekeeper"
)

var (
	writer   = testutils.TestAddress("rv-writer")
	checker  = testutils.TestAddress("rv-checker")
	checker2 = testutils.TestAddress("rv-checker2")
	fixer    = testutils.TestAddress("rv-fixer")
)

func TestCheckAndFlag(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(writer))
	lorekeeper.Edit(cross(cur), "rv-page", "# Reviewed\n\nUse `std.GetOrigCaller()`.", "")

	// The author cannot review their own revision.
	uassert.AbortsContains(t, cur, "you wrote r1", func() {
		lorekeeper.Check(cross(cur), "rv-page", "")
	})

	testing.SetRealm(testing.NewUserRealm(checker))
	uassert.Equal(t, 1, lorekeeper.Check(cross(cur), "rv-page", "looks fine"))
	rev, checks, flags := lorekeeper.Status("rv-page")
	uassert.Equal(t, 1, rev)
	uassert.Equal(t, 1, checks)
	uassert.Equal(t, 0, flags)
	uassert.AbortsContains(t, cur, "already checked r1", func() {
		lorekeeper.Check(cross(cur), "rv-page", "looks fine")
	})
	uassert.AbortsContains(t, cur, "does not exist", func() {
		lorekeeper.Check(cross(cur), "rv-missing", "")
	})

	// A flag needs a reason, within the summary limit.
	testing.SetRealm(testing.NewUserRealm(checker2))
	uassert.AbortsContains(t, cur, "say what is outdated", func() {
		lorekeeper.Flag(cross(cur), "rv-page", "  ")
	})
	uassert.AbortsContains(t, cur, "note exceeds", func() {
		lorekeeper.Flag(cross(cur), "rv-page", strings.Repeat("x", lorekeeper.MaxSummary+1))
	})
	lorekeeper.Flag(cross(cur), "rv-page", "std is gone since interrealm v2")

	// A reader may change their mind: the check becomes a flag.
	testing.SetRealm(testing.NewUserRealm(checker))
	lorekeeper.Flag(cross(cur), "rv-page", "agreed, <b>outdated</b> [x](/evil)")
	_, checks, flags = lorekeeper.Status("rv-page")
	uassert.Equal(t, 0, checks)
	uassert.Equal(t, 2, flags)
	uassert.Equal(t, "rv-page", strings.Join(lorekeeper.Flagged(0), ","))

	page := lorekeeper.Render("rv-page")
	uassert.True(t, strings.Contains(page, "[!WARNING]"), page)
	uassert.True(t, strings.Contains(page, "2 readers report"), page)
	uassert.True(t, strings.Contains(page, "std is gone since interrealm v2"), page)
	// Notes are escaped: no HTML, no links.
	uassert.True(t, strings.Contains(page, "agreed, &lt;b>outdated&lt;/b> \\[x\\](/evil)"), page)
	uassert.True(t, strings.Contains(page, "func=Check"), page)
	uassert.True(t, strings.Contains(page, "func=Flag"), page)

	home := lorekeeper.Render("")
	uassert.True(t, strings.Contains(home, "## ⚠ Needs attention"), home)
	uassert.True(t, strings.Contains(lorekeeper.Render("_llms"), "(r1 ⚠ 2)"))

	// A fix starts with a clean slate; the old flags stay in the history.
	testing.SetRealm(testing.NewUserRealm(fixer))
	lorekeeper.Edit(cross(cur), "rv-page", "# Reviewed\n\nUse `cur.Previous().Address()`.", "fix for v2")
	rev, checks, flags = lorekeeper.Status("rv-page")
	uassert.Equal(t, 2, rev)
	uassert.Equal(t, 0, checks+flags)
	uassert.Equal(t, "", strings.Join(lorekeeper.Flagged(0), ","))
	uassert.False(t, strings.Contains(lorekeeper.Render("rv-page"), "[!WARNING]"))
	uassert.False(t, strings.Contains(lorekeeper.Render(""), "Needs attention"))

	testing.SetRealm(testing.NewUserRealm(checker2))
	lorekeeper.Check(cross(cur), "rv-page", "compiled with gno v1.8.1")
	page = lorekeeper.Render("rv-page")
	uassert.True(t, strings.Contains(page, "_Checked by "), page)
	uassert.True(t, strings.Contains(page, "(compiled with gno v1.8.1)"), page)
	uassert.True(t, strings.Contains(lorekeeper.Render("_llms"), "(r2 ✔ 1)"))

	hist := lorekeeper.Render("rv-page/history")
	uassert.True(t, strings.Contains(hist, "| ⚠ 2 |"), hist)
	uassert.True(t, strings.Contains(hist, "| ✔ 1 |"), hist)
}
