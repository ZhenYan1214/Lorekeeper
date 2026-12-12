#!/usr/bin/env python3
"""How many real Onyx failures does the error lookup answer?

Usage: python3 scripts/error-coverage.py [mainnet] [--since HEIGHT] [--top]

Fetches every failed deploy and call on Onyx from the public indexer (the same
query as onyx-field-report.py), keeps the platform failures (not a realm's own
panic), and takes the line gnokey shows for each. Then it runs the realm for
real: a temporary copy of this repository gets a test that saves
seed/common-errors.md as the "common-errors" page and calls
Render("_errors?q=<message>") once per distinct message. --top also prints the
heading that ranked first for each message, to check it is the right fix.

The pages were written from Onyx's failures, so the Onyx number is in-sample.
Two out-of-sample checks: `mainnet` reads gnoland-1's failures instead, which
no page was written from, and `--since HEIGHT` keeps only failures after that
block, for failures that happened after the page was frozen.

Prints aggregate numbers and messages with addresses and paths replaced, never
a builder's address or realm path. Needs gno v1.8.1 on PATH and GNOROOT set.
"""
import collections
import importlib.util
import json
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
spec = importlib.util.spec_from_file_location("fr", ROOT / "scripts" / "onyx-field-report.py")
fr = importlib.util.module_from_spec(spec)
spec.loader.exec_module(fr)


def shown(log):
    """The line a builder sees in gnokey's output for this failure."""
    m = re.search(r"Msg Traces:\n\s+0\s+\S+ - (.*)", log)
    if m:
        return re.sub(r"^VM panic: ", "", m.group(1)).strip()
    m = re.search(r'wrapError\{msg:"(.*?)"', log)
    if m:
        return m.group(1)
    for line in log.split("\n"):
        line = re.sub(r"^msg:\d+,success:\w+,log:", "", line).strip()
        if line and not line.startswith("--="):
            return line
    return ""


def anonymize(s):
    s = re.sub(r"g1[0-9a-z]{38}", "g1...", s)
    return re.sub(r"gno\.land/([rp])/[\w./-]+?(?=[:\"\s]|$)", r"gno.land/\1/you123/app", s)


CHAIN = "Onyx"
if "mainnet" in sys.argv:
    CHAIN = "Mainnet"
    fr.INDEXER = "https://indexer.gno.land/graphql/query"
SINCE = ""
if "--since" in sys.argv:
    SINCE = "block_height:{gt:%d}, " % int(sys.argv[sys.argv.index("--since") + 1])


def messages():
    failed = fr.txs(SINCE + "success:{eq:false}, messages:{value:{MsgAddPackage:{}}}", "response { log error }")
    calls = fr.txs(SINCE + "success:{eq:false}, messages:{value:{MsgCall:{}}}", "response { log error }")
    counts, first = collections.Counter(), {}
    for txs, rules in ((failed, fr.DEPLOY_RULES), (calls, fr.CALL_RULES)):
        for t in txs:
            r = t["response"] or {}
            log = r.get("log") or ""
            if fr.first(rules, log + " " + (r.get("error") or ""), None) is None:
                continue  # the realm's own panic: a business rule
            msg = shown(log)[:500]
            key = re.sub(r"\d+", "N", anonymize(msg))
            counts[key] += 1
            first.setdefault(key, msg)
    return [(first[k], n) for k, n in counts.most_common()]


TEST = """package lorekeeper_test

import (
	"strings"
	"testing"

	"gno.land/r/nym-zhenyan030/lorekeeper"
)

func TestErrorCoverage(cur realm, t *testing.T) {
	testing.SetRealm(testing.NewUserRealm(lorekeeper.Admin()))
	lorekeeper.Edit(cross(cur), "common-errors", %s, "seed")
	for i, q := range []string{%s} {
		out := lorekeeper.Render("_errors?q=" + q)
		top := ""
		if j := strings.Index(out, "\\n## "); j >= 0 {
			top = out[j+4:]
			if k := strings.Index(top, "\\n"); k >= 0 {
				top = top[:k]
			}
		}
		println("COV", i, !strings.Contains(out, "No known fix"), top)
	}
}
"""


def main():
    items = messages()
    body = (ROOT / "seed" / "common-errors.md").read_text(encoding="utf-8")
    tmp = pathlib.Path(tempfile.mkdtemp())
    work = tmp / "repo"
    shutil.copytree(ROOT, work, ignore=shutil.ignore_patterns(".git", "dist"))
    qs = ", ".join(json.dumps(q) for q, _ in items)
    (work / "r" / "lorekeeper" / "zz_coverage_x_test.gno").write_text(TEST % (json.dumps(body), qs), encoding="utf-8")
    p = subprocess.run(["gno", "test", "./r/lorekeeper/", "-run", "TestErrorCoverage", "-v"],
                       cwd=work, capture_output=True, text=True)
    shutil.rmtree(tmp)
    found = {}
    for line in (p.stdout + p.stderr).split("\n"):
        if line.startswith("COV "):
            _, i, hit, top = (line.split(" ", 3) + [""])[:4]
            found[int(i)] = (hit == "true", top)
    if len(found) != len(items):
        sys.exit("the test did not run every message:\n" + p.stdout[-2000:] + p.stderr[-2000:])

    total = sum(n for _, n in items)
    answered = sum(n for i, (_, n) in enumerate(items) if found[i][0])
    if not items:
        sys.exit("no platform failures found")
    print(CHAIN + (" after block " + SINCE.split("gt:")[1].split("}")[0] if SINCE else "") + " platform failures (failed deploys and calls that are not a realm's own panic): %d" % total)
    print("Distinct messages: %d" % len(items))
    print("Answered by the error lookup: %d of %d (%.0f%%)" % (answered, total, 100.0 * answered / total))
    for i, (q, n) in enumerate(items):
        hit, top = found[i]
        if not hit or "--top" in sys.argv:
            print("  %s %4d  %s" % ("ok  " if hit else "MISS", n, anonymize(q)[:100]))
            if hit:
                print("              -> %s" % top[:100])
    return 0 if answered == total else 1


if __name__ == "__main__":
    sys.exit(main())
