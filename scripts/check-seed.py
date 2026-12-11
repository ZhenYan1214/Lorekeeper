"""Checks the pages in seed/ against the wiki's rules before they go on chain.

Usage: python scripts/check-seed.py

- size: at most 16000 bytes (the realm's limit), warn above 12000
- no literal backslash-n or backslash-t: the browser edit form would turn
  them into a real line break or tab
- no line starting with a gnoweb form tag: the wiki neutralizes those
- starts with "# Title"
- every [[link]] points at a page in seed/ (a missing one is reported, since
  it renders as "not written yet")
"""

import pathlib
import re
import sys

SEED = pathlib.Path(__file__).resolve().parent.parent / "seed"
FORM = re.compile(r"^[ \t]*<(gno-form|gno-input|gno-textarea|gno-select)", re.I)
# Deliberate exceptions: gnoweb-tags shows a form example (displayed with
# "&lt;"), and welcome demonstrates a link to a page that does not exist.
FORMS_OK = {"gnoweb-tags"}
MISSING_OK = {"your-project"}
LINK = re.compile(r"\[\[([^\]|]+)(?:\|[^\]]*)?\]\]")


def slug(text):
    text = text.strip().lower()
    if "/" in text:  # a package path links to its docs page
        return text.removeprefix("gno.land/").replace("/", ".")
    s = re.sub(r"[ _]+", "-", text)
    return re.sub(r"-+", "-", s).strip("-")


def strip_code(md):
    out, fence = [], None
    for line in md.split("\n"):
        t = line.lstrip(" \t")
        if fence:
            if t.startswith(fence) and t.strip(fence[0] + " \t") == "":
                fence = None
            continue
        m = re.match(r"(`{3,}|~{3,})", t)
        if m:
            fence = m.group(1)
            continue
        out.append(re.sub(r"`[^`]*`", "", line))
    return "\n".join(out)


def main():
    pages = sorted(SEED.glob("*.md"))
    names = {p.stem for p in pages}
    bad = 0
    for p in pages:
        md = p.read_text(encoding="utf-8")
        size = len(md.encode("utf-8"))
        problems = []
        if size > 16000:
            problems.append(f"too big: {size} bytes")
        elif size > 12000:
            problems.append(f"warning: {size} bytes")
        if "\\n" in md or "\\t" in md:
            problems.append("contains a literal \\n or \\t")
        for i, line in enumerate(md.split("\n"), 1):
            if FORM.match(line) and p.stem not in FORMS_OK:
                problems.append(f"line {i} starts with a form tag")
        if not md.startswith("# "):
            problems.append("does not start with '# Title'")
        missing = sorted({slug(m) for m in LINK.findall(strip_code(md))} - names - MISSING_OK)
        if missing:
            problems.append("links to missing pages: " + ", ".join(missing))
        status = "ok" if not problems else "; ".join(problems)
        if any(not x.startswith("warning") for x in problems):
            bad += 1
        print(f"{p.stem:24} {size:6} B  {status}")
    print(f"\n{len(pages)} pages, {bad} with problems")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
