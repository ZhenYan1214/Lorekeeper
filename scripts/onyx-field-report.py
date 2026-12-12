#!/usr/bin/env python3
"""What actually broke on Onyx: counts failed deploys, packages that never went
live, and failed calls, from the public Onyx indexer. Prints aggregate numbers
only, never a builder's address or realm path.

Usage:
  python3 scripts/onyx-field-report.py                 # deploys and calls
  python3 scripts/onyx-field-report.py --lint DIR      # also type-check every package
                                                       # that never went live (needs gno v1.8.1;
                                                       # their source is written to DIR)
  python3 scripts/onyx-field-report.py --json out.json # also save the numbers

Standard library only. The source written to DIR is other people's code: it is
only type-checked with `gno lint`, never run.
"""
import argparse
import collections
import json
import os
import re
import shutil
import subprocess
import sys
import urllib.request

INDEXER = "https://indexer.onyx.testnets.gno.land/graphql/query"
RECENT = 2000  # packages deployed in the last RECENT blocks may still be waiting for approval


def gql(query, timeout=600):
    req = urllib.request.Request(INDEXER, data=json.dumps({"query": query}).encode(),
                                 headers={"content-type": "application/json"})
    with urllib.request.urlopen(req, timeout=timeout) as r:
        data = json.load(r)
    if "errors" in data:
        sys.exit("indexer error: %s" % data["errors"])
    return data["data"]


def txs(where, fields):
    return gql("{ getTransactions(where:{%s}, limit: 1000000) { %s } }" % (where, fields))["getTransactions"]


def first(rules, text, default):
    for name, rx in rules:
        if re.search(rx, text):
            return name
    return default


# Failed deploys: the first matching rule wins.
DEPLOY_RULES = [
    ("package name does not match the last path element", r"does not match path element"),
    ("invalid package name (e.g. a hyphen)", r"invalid package name|invalid file .*invalid package name"),
    ("files not sorted by name", r"unsorted files"),
    ("coins sent with the deploy (refused under the inert policy)", r"cannot be sent to a pure package"),
    ("missing or invalid gnomod.toml", r"gnomod\.toml"),
    ("path already taken", r"package already exists"),
    ("namespace not owned by the sender", r"not authorized to deploy"),
    ("out of gas", r"out of gas"),
    ("not enough GNOT", r"insufficient (coins|account funds)"),
]

# Failed calls. Everything else is a realm's own panic: a business rule, not a trap.
CALL_RULES = [
    ("out of gas (gas wanted too low)", r"out of gas"),
    ("caller could not pay the storage deposit", r"lockStorageDeposit failed|not enough deposit to cover"),
    ("not enough GNOT for fee or -send", r"insufficient (coins|account funds)"),
    ("wrong number of -args", r"wrong number of arguments"),
    ("an -args value of the wrong type", r"error parsing|strconv\.Parse"),
    ("called through a realm or script, origin call required", r"invalid non-origin call"),
    ("non-crossing function called with MsgCall", r"is non-crossing and cannot be called"),
    ("called a realm that was not live yet (\"unexpected node with location\")", r"unexpected node with location"),
    ("called a function that does not exist (\"name X not declared\")", r"name \w+ not declared"),
    ("other VM error", r"recovered:"),
]

# Type errors in packages that never went live, by rule of the AI page (ai-context).
LINT_RULES = [
    ("rule 1: import \"std\"", r'"std"|undefined: std\b|stdlibs/std\b'),
    ("rule 5: v, ok := tree.Get(k)", r"Get returns 1 value"),
    ("rule 3: runtime.* function that does not exist", r"undefined: runtime\."),
    ("rules 6-7: old banker API", r"NewBanker|undefined: banker\.|OriginSend"),
    ("rule 4: old library path (p/demo, no /v0)", r"gno\.land/p/demo/|gno\.land/p/nt/[a-z0-9_]+(/[a-z0-9_]+)*: no such|unknown import path"),
    ("rule 2: crossing call or cur realm", r"crossing|cross\(|cur-call|realm first argument|\(.*realm\)"),
    ("rule 10: Go standard library Gno does not have", r"stdlibs/[a-z]|could not import"),
]


def deploys(height):
    ok = txs("success:{eq:true}, messages:{value:{MsgAddPackage:{}}}",
             "block_height messages { value { ... on MsgAddPackage { creator package { path } } } }")
    added = {}
    for t in ok:
        if t["block_height"] == 0:
            continue  # genesis
        for m in t["messages"]:
            v = m["value"] or {}
            if v.get("package"):
                added[v["package"]["path"]] = (t["block_height"], v["creator"])
    enabled = set()
    for t in txs("success:{eq:true}, messages:{value:{MsgEnablePackage:{}}}",
                 "messages { value { ... on MsgEnablePackage { pkg_path } } }"):
        for m in t["messages"]:
            if (m["value"] or {}).get("pkg_path"):
                enabled.add(m["value"]["pkg_path"])
    stuck = {p: hc for p, hc in added.items() if p not in enabled and hc[0] < height - RECENT}
    failed = txs("success:{eq:false}, messages:{value:{MsgAddPackage:{}}}",
                 "response { log error } messages { value { ... on MsgAddPackage { creator } } }")
    return added, stuck, failed


def calls():
    return txs("success:{eq:false}, messages:{value:{MsgCall:{}}}",
               "response { log error } messages { value { ... on MsgCall { caller pkg_path } } }")


def group(items, rules, default):
    """items: (text, who). Returns {category: [tx count, set of who]}."""
    out = collections.OrderedDict()
    for text, who in items:
        k = first(rules, text, default)
        out.setdefault(k, [0, set()])
        out[k][0] += 1
        out[k][1].add(who)
    return out


def fetch_sources(stuck, outdir):
    """Writes each never-live package to outdir/NNN/, looked up by its deploy height."""
    by_h = collections.defaultdict(set)
    for p, (h, _) in stuck.items():
        by_h[h].add(p)
    dirs = {}
    for h, paths in sorted(by_h.items()):
        for t in txs("block_height:{eq:%d}, success:{eq:true}" % h,
                     "messages { value { ... on MsgAddPackage { package { path files { name body } } } } }"):
            for m in t["messages"]:
                pkg = (m["value"] or {}).get("package")
                if not pkg or pkg["path"] not in paths:
                    continue
                d = os.path.join(outdir, "%03d" % len(dirs))
                os.makedirs(d, exist_ok=True)
                for f in pkg["files"]:
                    name = os.path.basename(f["name"])
                    if re.fullmatch(r"[\w.\-]+", name):
                        with open(os.path.join(d, name), "w", encoding="utf-8", newline="\n") as fh:
                            fh.write(f["body"])
                dirs[pkg["path"]] = d
    return dirs


def lint(dirs, stuck):
    gno = shutil.which("gno")
    if not gno:
        sys.exit("--lint needs gno v1.8.1 on PATH")
    res = {"type-checks clean": [0, set()], "not checked (imports another builder's package)": [0, set()]}
    rules = collections.OrderedDict((n, [0, set()]) for n, _ in LINT_RULES)
    rules["other type error"] = [0, set()]
    broken = [0, set()]
    for path, d in dirs.items():
        who = stuck[path][1]
        try:
            p = subprocess.run([gno, "lint", "."], cwd=d, capture_output=True, text=True, timeout=120)
        except subprocess.TimeoutExpired:
            p = subprocess.CompletedProcess([], 1, "", "lint timed out")
        lines = [l for l in (p.stdout + p.stderr).splitlines() if l.strip() and "downloading" not in l]
        if p.returncode == 0:
            k = "type-checks clean"
        else:
            # A missing import that is not a standard library path is someone's own package.
            real = [l for l in lines if not re.search(r"pkg/mod/gno\.land/(p|r)/(?!nt/|demo/)", l)]
            if not real or real == ["lint timed out"]:
                k = "not checked (imports another builder's package)"
            else:
                k = None
                broken[0] += 1
                broken[1].add(who)
                text = "\n".join(real)
                hit = False
                for name, rx in LINT_RULES:
                    if re.search(rx, text):
                        rules[name][0] += 1
                        rules[name][1].add(who)
                        hit = True
                if not hit:
                    rules["other type error"][0] += 1
                    rules["other type error"][1].add(who)
        if k:
            res[k][0] += 1
            res[k][1].add(who)
    return res, broken, rules


def show(title, groups):
    print("\n" + title)
    for k, (n, who) in sorted(groups.items(), key=lambda kv: -kv[1][0]):
        print("  %5d  from %3d  %s" % (n, len(who), k))


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--lint", metavar="DIR", help="type-check packages that never went live; their source goes to DIR")
    ap.add_argument("--json", metavar="FILE")
    a = ap.parse_args()

    height = gql("{ latestBlockHeight }")["latestBlockHeight"]
    added, stuck, failed = deploys(height)
    creators = {c for _, c in added.values()}
    print("Onyx (onyx-1), indexer at block %d" % height)
    print("Packages deployed after genesis: %d paths, by %d addresses" % (len(added), len(creators)))
    print("Never went live (no MsgEnablePackage, older than %d blocks): %d paths, by %d addresses"
          % (RECENT, len(stuck), len({c for _, c in stuck.values()})))

    def who(t, key):
        return next(((m["value"] or {}).get(key) for m in t["messages"] if (m["value"] or {}).get(key)), "?")

    dep = group(((t["response"]["log"] + t["response"]["error"], who(t, "creator")) for t in failed),
                DEPLOY_RULES, "other")
    show("Failed deploys: %d transactions   (count, distinct senders, cause)" % len(failed), dep)

    fc = calls()
    cg = group(((t["response"]["log"] + t["response"]["error"], who(t, "caller")) for t in fc),
               CALL_RULES, "the realm's own panic (a business rule)")
    show("Failed calls: %d transactions on %d realms   (count, distinct callers, cause)"
         % (len(fc), len({who(t, "pkg_path") for t in fc})), cg)

    out = {"height": height, "deployed_paths": len(added), "deployers": len(creators),
           "never_live": len(stuck), "never_live_deployers": len({c for _, c in stuck.values()}),
           "failed_deploys": {k: [n, len(w)] for k, (n, w) in dep.items()},
           "failed_calls": {k: [n, len(w)] for k, (n, w) in cg.items()}}

    if a.lint:
        os.makedirs(a.lint, exist_ok=True)
        dirs = fetch_sources(stuck, a.lint)
        res, broken, rules = lint(dirs, stuck)
        show("Never-live packages, type-checked with %s" % subprocess.run(
            ["gno", "version"], capture_output=True, text=True).stdout.strip(), res)
        print("  %5d  from %3d  do not compile" % (broken[0], len(broken[1])))
        show("Why they do not compile, by AI-page rule (a package can match several)", rules)
        out["lint"] = {k: [n, len(w)] for k, (n, w) in list(res.items()) + list(rules.items())}
        out["lint"]["do not compile"] = [broken[0], len(broken[1])]

    if a.json:
        with open(a.json, "w", encoding="utf-8", newline="\n") as fh:
            json.dump(out, fh, indent=1)


if __name__ == "__main__":
    main()
