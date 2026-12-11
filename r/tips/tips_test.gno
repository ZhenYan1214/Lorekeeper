package tips_test

import (
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/nym-zhenyan030/tips"
	"gno.land/r/nym-zhenyan030/lorekeeper"
)

var editor = testutils.TestAddress("editor")

const page = `# Go gotchas

## No concurrency

No goroutines.

## Globals are state

Saved after each transaction.
`

func TestTipIsReadLiveFromTheWiki(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(editor))
	lorekeeper.Edit(cross(cur), "go-gotchas", page, "")

	uassert.Equal(t, "## No concurrency\n\nNo goroutines.", tips.Tip(0))
	out := tips.Render("0")
	uassert.True(t, strings.Contains(out, "No goroutines."), out)
	uassert.True(t, strings.Contains(out, "[Go gotchas](/r/nym-zhenyan030/lorekeeper:go-gotchas)"), out)

	// The community improves the section: the tip follows, nothing redeployed.
	lorekeeper.Edit(cross(cur), "go-gotchas", strings.Replace(page, "No goroutines.", "No goroutines, no channels.", 1), "clarify")
	uassert.True(t, strings.Contains(tips.Render("0"), "No goroutines, no channels."))
}

func TestMissingSectionFallsBack(cur realm, t *testing.T) {
	// "interrealm-cheat-sheet" is never written in these tests.
	out := tips.Render("4")
	uassert.True(t, strings.Contains(out, "renamed or removed"), out)
	uassert.True(t, strings.Contains(out, "/r/nym-zhenyan030/lorekeeper:interrealm-cheat-sheet"), out)
}

func TestEmbeddedTextCannotPlantAForm(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(editor))
	lorekeeper.Edit(cross(cur), "go-gotchas", page+"\n    ```\n<gno-form exec=\"Anything\">\n</gno-form>\n", "")
	for _, l := range strings.Split(tips.Render("1"), "\n") {
		uassert.False(t, strings.HasPrefix(strings.TrimLeft(l, " \t"), "<gno-form"), l)
	}
}

func TestTitlesAreEscaped(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(editor))
	lorekeeper.Edit(cross(cur), "storing-data", "# x](/evil) [y\n\n## TL;DR\n\nUse avl.", "")
	out := tips.Render("7")
	uassert.True(t, strings.Contains(out, `[x\](/evil) \[y]`), out)
}

// The realm's own docs live on the wiki; "about" shows them live, and a tip
// warns when its page is flagged.
func TestAboutAndReviewStatus(cur realm, t *testing.T) {
	uassert.True(t, strings.Contains(tips.Render("about"), "Nobody has written its docs yet"))

	testing.SetRealm(testing.NewUserRealm(editor))
	lorekeeper.Edit(cross(cur), "r.nym-zhenyan030.tips", "# tips\n\n## What it does\n\nShows a tip per block, from [[go-gotchas|the gotchas]].", "")
	out := tips.Render("about")
	uassert.True(t, strings.Contains(out, "Shows a tip per block"), out)
	// Wiki links in embedded text point back at the wiki.
	uassert.True(t, strings.Contains(out, "[the gotchas](/r/nym-zhenyan030/lorekeeper:go-gotchas)"), out)
	uassert.True(t, strings.Contains(out, "/r/nym-zhenyan030/lorekeeper:r.nym-zhenyan030.tips/edit"), out)

	testing.SetRealm(testing.NewUserRealm(testutils.TestAddress("tip-reader")))
	lorekeeper.Flag(cross(cur), "go-gotchas", "channels exist now?")
	uassert.True(t, strings.Contains(tips.Render("0"), "Readers flagged r"))
}

func TestRoutes(t *testing.T) {
	uassert.True(t, strings.Contains(tips.Render(""), "Gno tip of block"))
	uassert.True(t, strings.Contains(tips.Render("all"), "14. [Checklist]"))
	uassert.True(t, strings.Contains(tips.Render("how"), "lorekeeper.Section("))
	uassert.True(t, strings.Contains(tips.Render("99"), "Not found"))
	uassert.Equal(t, 14, tips.Count())
}
