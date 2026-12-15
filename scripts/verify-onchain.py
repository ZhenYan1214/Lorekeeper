#!/usr/bin/env python3
"""Checks that what is on chain is exactly what is in this repository.

  python3 scripts/verify-onchain.py            # Onyx
  python3 scripts/verify-onchain.py local      # a local gnodev chain
  python3 scripts/verify-onchain.py mainnet g1youraddress
                                               # mainnet, against dist/mainnet

1. Every file of p/linediff, r/lorekeeper and r/tips, as stored on chain
   (vm/qfile), must be byte-identical to the file here.
2. Every seed page must exist, and its current body (Source) must equal
   seed/<slug>.md. A page someone edited after seeding shows up as changed,
   with its revision count: that is expected on a live wiki, so read the
   diff before calling it a problem.

Needs gnokey on PATH. Exits 1 if a package file differs or a page is missing.
"""
import ast
import pathlib
import re
import subprocess
import sys

NS = "nym-zhenyan030"
REMOTES = {
    "onyx": "https://rpc.onyx.testnets.gno.land:443",
    "mainnet": "https://rpc.gno.land:443",
    "local": "http://127.0.0.1:26657",
}
PACKAGES = {
    f"gno.land/p/{NS}/linediff": "p/linediff",
    f"gno.land/r/{NS}/lorekeeper": "r/lorekeeper",
    f"gno.land/r/{NS}/tips": "r/tips",
}
WIKI = f"gno.land/r/{NS}/lorekeeper"
ROOT = pathlib.Path(__file__).resolve().parent.parent


def query(path, data, remote):
    out = subprocess.run(
        ["gnokey", "query", path, "-data", data, "-remote", remote],
        capture_output=True, text=True, encoding="utf-8", timeout=60,
    )
    if out.returncode != 0:
        raise RuntimeError((out.stderr or out.stdout).strip()[:300])
    text = out.stdout
    i = text.find("data: ")
    if i < 0:
        raise RuntimeError("unexpected answer: " + text[:200])
    return text[i + len("data: "):]


def qeval_string(expr, remote):
    raw = query("vm/qeval", expr, remote).strip()
    m = re.fullmatch(r'\((".*") string\)', raw, re.S)
    if not m:
        raise RuntimeError("not a string: " + raw[:120])
    return ast.literal_eval(m.group(1))


def renamed_cur(text):
    """linediff.gno as stored on Onyx, with longestRun's `cur` renamed to `run`."""
    i = text.find("func longestRun(")
    j = text.find("\n}\n", i)
    if i < 0 or j < 0:
        return text
    return text[:i] + re.sub(r"\bcur\b", "run", text[i:j]) + text[j:]


def main():
    global NS, PACKAGES, WIKI, ROOT
    target = sys.argv[1] if len(sys.argv) > 1 else "onyx"
    if target == "mainnet":
        # The mainnet copy is built for the deployer's address by build-mainnet.py.
        if len(sys.argv) < 3:
            sys.exit("usage: verify-onchain.py mainnet g1youraddress")
        NS = sys.argv[2]
        ROOT = ROOT / "dist" / "mainnet"
        PACKAGES = {k.replace("nym-zhenyan030", NS): v for k, v in PACKAGES.items()}
        WIKI = f"gno.land/r/{NS}/lorekeeper"
    remote = REMOTES.get(target, sys.argv[-1])
    print("chain:", remote)
    bad = 0

    for pkg, local in PACKAGES.items():
        try:
            names = [n for n in query("vm/qfile", pkg, remote).split("\n") if n.strip()]
        except RuntimeError as e:
            print(f"FAIL {pkg}: {e}")
            bad += 1
            continue
        here = sorted(p.name for p in (ROOT / local).iterdir()
                      if p.suffix == ".gno" or p.name == "gnomod.toml")
        ok = 0
        for n in names:
            onchain = query("vm/qfile", f"{pkg}/{n}", remote)
            if n == "gnomod.toml":
                # The chain appends an "[addpkg]" table to the file: the
                # creator and, from gno 1.9, the height and the deposit cap.
                m = re.search(r'\n*\[addpkg\]\s*\n(?:\s*\w+\s*=.*\n?)*\s*$', onchain)
                if m:
                    who = re.search(r'creator\s*=\s*"([^"]*)"', m.group(0))
                    print(f"    {pkg}: deployed by {who.group(1) if who else '?'}")
                    onchain = onchain[:m.start()]
            f = ROOT / local / n
            if not f.exists():
                print(f"FAIL {pkg}/{n}: on chain, not in the repository")
                bad += 1
            elif f.read_text(encoding="utf-8").rstrip("\n") != onchain.rstrip("\n"):
                if n == "linediff.gno" and renamed_cur(onchain).rstrip("\n") == f.read_text(encoding="utf-8").rstrip("\n"):
                    # Deployed under gno v1.8.1 with a local variable named `cur`.
                    # v1.9.0 refuses that name in new deploys, so the repository
                    # calls it `run`; a deployed package cannot be changed.
                    print(f"    {pkg}/{n}: identical except one local variable (`cur` on chain, `run` here; see README)")
                    ok += 1
                    continue
                print(f"FAIL {pkg}/{n}: differs from {local}/{n}")
                bad += 1
            else:
                ok += 1
        # Test files are not always stored on chain, so only other files count.
        missing = [n for n in here if n not in names and not n.endswith("_test.gno")
                   and not n.endswith("_filetest.gno")]
        for n in missing:
            print(f"FAIL {pkg}: {n} is in the repository but not on chain")
            bad += 1
        print(f"{'ok  ' if not missing and ok == len(names) else '    '}{pkg}: {ok}/{len(names)} files identical")

    pages = sorted((ROOT / "seed").glob("*.md"))
    same = changed = 0
    for f in pages:
        slug = f.stem
        try:
            body = qeval_string(f'{WIKI}.Source("{slug}")', remote)
        except RuntimeError as e:
            print(f"FAIL page {slug}: {e}")
            bad += 1
            continue
        want = f.read_text(encoding="utf-8").replace("\r", "").rstrip("\n")
        if body == "":
            print(f"FAIL page {slug}: missing")
            bad += 1
        elif body.rstrip("\n") == want:
            same += 1
        else:
            changed += 1
            print(f"note page {slug}: differs from seed/{slug}.md (edited after seeding?)")
    print(f"{'ok  ' if same == len(pages) else '    '}pages: {same}/{len(pages)} identical to seed/, {changed} changed")

    if bad:
        print(f"{bad} problem(s)")
        sys.exit(1)
    print("everything on chain matches the repository")


if __name__ == "__main__":
    main()
