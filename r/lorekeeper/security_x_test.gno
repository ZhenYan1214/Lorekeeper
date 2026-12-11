package lorekeeper_test

import (
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/nym-zhenyan030/lorekeeper"
)

var mallory = testutils.TestAddress("mallory")

// liveForms counts the lines gnoweb would open a form on: <gno-form as the
// first thing on a source line (gnoweb's tagStartsSourceLine).
func liveForms(md string) int {
	n := 0
	for _, l := range strings.Split(md, "\n") {
		t := strings.ToLower(strings.TrimLeft(l, " \t"))
		if strings.HasPrefix(t, "<gno-form") {
			n++
		}
	}
	return n
}

// Each body tries to make the wiki's fence tracking disagree with
// goldmark's, so that a form the wiki thinks is code renders as a form.
var plantedForms = map[string]string{
	"indented-fence": "Intro\n\n    ```\n<gno-form exec=\"SetAdmin\">\n<gno-input name=\"newAdmin\" value=\"g1x\" readonly=\"true\" />\n</gno-form>",
	"list-fence":     "- item\n  ```\n<gno-form exec=\"Lock\">\n<gno-input name=\"slug\" value=\"x\" />\n</gno-form>\n```",
	"html-comment":   "<!--\n\n```\n-->\n<gno-form exec=\"Lock\">\n</gno-form>\n```",
	"tilde-unclosed": "~~~\n<gno-form exec=\"Lock\">\n</gno-form>",
	"upper-in-code":  "```\n<GNO-FORM exec=\"Lock\">\n</gno-form>\n```",
	"tab-indent":     "text\n\t<gno-form exec=\"Lock\">\n\t</gno-form>",
	"in-section":     "# T\n\n## S\n\n    ```\n<gno-form exec=\"Lock\">\n</gno-form>",
}

func TestNoPlantedFormRenders(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(mallory))
	for slug, body := range plantedForms {
		lorekeeper.Edit(cross(cur), "sec-"+slug, body, "")
		slug = "sec-" + slug
		uassert.Equal(t, 0, liveForms(lorekeeper.Render(slug)), slug+": page view")
		uassert.Equal(t, 0, liveForms(lorekeeper.Render(slug+"/rev/1")), slug+": revision view")
		// The raw view is left out on purpose: it shows the exact text
		// inside a top-level fence that the wiki writes itself, longer than
		// any backtick run in the body, so the body cannot end it.
		uassert.Equal(t, 0, liveForms(lorekeeper.Page(slug)), slug+": Page")
		uassert.Equal(t, 0, liveForms(lorekeeper.PageAt(slug, 1)), slug+": PageAt")
		uassert.Equal(t, 0, liveForms(lorekeeper.Section(slug, "S")), slug+": Section")
		// The exact text is still there for whoever needs it.
		uassert.Equal(t, body, lorekeeper.Source(slug))
	}
	// The edit view has exactly one form: the wiki's own.
	uassert.Equal(t, 1, liveForms(lorekeeper.Render("sec-indented-fence/edit")))
}

func TestBackslashCannotUnescape(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(mallory))
	evil := `\[click\](/r/x$help&func=SetAdmin)`
	lorekeeper.Edit(cross(cur), "sec-escape", "# "+evil+"\n\nbody", evil)
	want := `\\\[click\\\](/r/x$help&func=SetAdmin)`
	for _, path := range []string{"", "sec-escape/history", "sec-escape/edit", "_llms"} {
		out := lorekeeper.Render(path)
		uassert.True(t, strings.Contains(out, want), path+" escapes the backslash")
		// An escaped backslash followed by a bare bracket would be a link.
		rest := strings.ReplaceAll(out, `\\\[click`, "")
		uassert.False(t, strings.Contains(rest, `\\[click`), path+" has no live bracket")
	}
}

func TestListsArePaginated(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(mallory))
	for i := 0; i < 55; i++ {
		testing.SkipHeights(100) // stay under the rate limit
		lorekeeper.Edit(cross(cur), "sec-many", "# Many\n\nversion "+strings.Repeat("x", i+1), "")
	}
	first := lorekeeper.Render("sec-many/history")
	uassert.True(t, strings.Contains(first, "[r55]("), "newest row on page 1")
	uassert.False(t, strings.Contains(first, "[r5]("), "old rows not on page 1")
	uassert.True(t, strings.Contains(first, "page 1 of 2"), first)
	second := lorekeeper.Render("sec-many/history?page=2")
	uassert.True(t, strings.Contains(second, "[r5]("), "old rows on page 2")
	uassert.False(t, strings.Contains(second, "[r55]("), "newest row not on page 2")
}

// A line of thousands of "<" used to cost quadratic gas to render, enough to
// push a page past the query gas cap. It must render, with every "<" kept.
func TestLongLineOfAngles(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(mallory))
	angles := strings.Repeat("<", 3000)
	lorekeeper.Edit(cross(cur), "sec-angles", "# Angles\n\nhello "+angles, "")
	out := lorekeeper.Render("sec-angles")
	uassert.True(t, strings.Contains(out, angles), "angles kept as text")
	uassert.True(t, strings.Contains(lorekeeper.Page("sec-angles"), angles), "embed works too")
}

// Past maxRenderedLinks, links on one page are shown as plain text, so a page
// full of links cannot cost one lookup each.
func TestManyLinksAreCapped(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(mallory))
	lorekeeper.Edit(cross(cur), "sec-links", "# Links\n\n"+strings.Repeat("[[sec-nowhere]] ", 900), "")
	out := lorekeeper.Render("sec-links")
	uassert.Equal(t, 200, strings.Count(out, ":_new?slug=sec-nowhere"), "200 links resolved")
	uassert.True(t, strings.Contains(out, "sec-nowhere sec-nowhere"), "the rest as text")
}

// Text from the URL is echoed escaped, so a crafted link cannot put a working
// call link on the wiki's own pages.
func TestURLInputCannotMakeLinks(cur realm, t *testing.T) {
	evil := "[Claim your reward](/r/nym-zhenyan030/lorekeeper$help&func=SetAdmin&newAdmin=g1evil)"
	for _, out := range []string{
		lorekeeper.Render("_docs?path=" + evil),
		lorekeeper.Render(evil),
	} {
		uassert.False(t, strings.Contains(out, "[Claim your reward]("), "no live link")
	}
}

// gno-button is a first-party call to action: page text cannot wear it.
func TestGnoButtonNeutralized(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(mallory))
	body := "# B\n\nClick: <gno-button href=\"$help&func=Lock\" label=\"Continue\" />\n\n<gno-button href=\"$help&func=Lock\" label=\"Go\" />"
	lorekeeper.Edit(cross(cur), "sec-button", body, "")
	for _, out := range []string{lorekeeper.Render("sec-button"), lorekeeper.Page("sec-button")} {
		uassert.False(t, strings.Contains(out, "<gno-button"), "button neutralized")
	}
}
