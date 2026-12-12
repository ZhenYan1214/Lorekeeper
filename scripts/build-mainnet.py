#!/usr/bin/env python3
"""Builds a copy of the packages and seed pages for another namespace.

  python3 scripts/build-mainnet.py g1youraddress            # -> dist/mainnet
  python3 scripts/build-mainnet.py g1youraddress dist/other

The repository is written for gno.land/r/nym-zhenyan030 on Onyx. On mainnet
(gnoland-1) builders deploy under their own address, gno.land/r/g1..., so every
package path, import, test and wiki link must name that namespace instead.
This script copies p/linediff, r/lorekeeper, r/tips and seed/ to the output
folder and rewrites them:

- "https://onyx.testnets.gno.land/r/nym-zhenyan030" -> "https://gno.land/r/<ns>"
  (and the same for /p/), so links to this wiki point at the mainnet wiki;
- every other "nym-zhenyan030" -> "<ns>": package paths, imports, tests,
  realm docs slugs such as r.nym-zhenyan030.lorekeeper, and their file names.

Links to other Onyx pages (the faucet, the field report's data) are left alone:
they are about Onyx. Run `gno test ./...` in the output folder before deploying.

It also copies linediff's code into the lorekeeper realm (r/lorekeeper/linediff.gno,
functions renamed Diff -> ldDiff and so on), so the realm imports no package of
ours. On mainnet every new package waits for an approver, and realms wait
longest (scripts/approval-times.py): one package to approve instead of two in a
row. p/linediff is still built, to deploy on its own as a reusable package.
Pass --separate-linediff to keep the import instead.
"""
import pathlib
import re
import shutil
import sys

OLD = "nym-zhenyan030"
ROOT = pathlib.Path(__file__).resolve().parent.parent
PARTS = ["p/linediff", "r/lorekeeper", "r/tips", "seed"]


def rewrite(text, ns):
    text = re.sub(r"https://onyx\.testnets\.gno\.land/([rp])/" + OLD,
                  lambda m: f"https://gno.land/{m.group(1)}/{ns}", text)
    return text.replace(OLD, ns)


LD_FUNCS = ["Lines", "Diff", "DiffLines", "DiffLimit", "DiffLinesLimit", "ChangeStats",
            "Stats", "Unified", "UnifiedGutter", "Markdown", "MarkdownGutter",
            "longestRun", "render"]


def inline_linediff(out, ns):
    """Moves linediff into the lorekeeper realm as unexported ld* functions."""
    src, dst = out / "p" / "linediff", out / "r" / "lorekeeper"
    taken = re.compile(r"^(?:func|var|const|type) (\w+)", re.M)
    have = set()
    for f in dst.glob("*.gno"):
        if f.name.endswith("_test.gno") and "package lorekeeper_test" in f.read_text(encoding="utf-8"):
            continue
        have |= set(taken.findall(f.read_text(encoding="utf-8")))
    for name in ("linediff.gno", "linediff_test.gno"):
        text = (src / name).read_text(encoding="utf-8").replace("package linediff", "package lorekeeper", 1)
        for fn in LD_FUNCS:
            text = re.sub(r"(?<![\w.])%s(?=\()" % fn, "ld" + fn[0].upper() + fn[1:], text)
        clash = (set(taken.findall(text)) & have) - {"init"}
        if clash:
            sys.exit(f"inlining linediff: names already used in lorekeeper: {sorted(clash)}")
        (dst / name).write_text(text, encoding="utf-8")
    imp = re.compile(r'^\s*"gno\.land/p/%s/linediff"\n' % re.escape(ns), re.M)
    for f in dst.glob("*.gno"):
        if f.name.startswith("linediff"):
            continue
        text = f.read_text(encoding="utf-8")
        new = imp.sub("", text)
        new = re.sub(r"\blinediff\.(\w+)\(", lambda m: "ld" + m.group(1) + "(" if m.group(1) in LD_FUNCS else m.group(1) + "(", new)
        new = re.sub(r"\blinediff\.(\w+)", r"\1", new)
        if new != text:
            f.write_text(new, encoding="utf-8")


def main():
    separate = "--separate-linediff" in sys.argv
    sys.argv = [a for a in sys.argv if a != "--separate-linediff"]
    if len(sys.argv) < 2:
        print(__doc__.strip().split("\n\n")[0], file=sys.stderr)
        sys.exit(2)
    ns = sys.argv[1]
    if not re.fullmatch(r"[a-z][a-z0-9_-]*", ns):
        sys.exit(f"not a namespace: {ns!r}")
    out = pathlib.Path(sys.argv[2]) if len(sys.argv) > 2 else ROOT / "dist" / "mainnet"
    if out.exists():
        shutil.rmtree(out)
    n = 0
    for part in PARTS:
        for src in sorted((ROOT / part).rglob("*")):
            if not src.is_file():
                continue
            rel = src.relative_to(ROOT).as_posix().replace(OLD, ns)
            dst = out / rel
            dst.parent.mkdir(parents=True, exist_ok=True)
            data = src.read_bytes().replace(b"\r", b"")
            dst.write_bytes(rewrite(data.decode("utf-8"), ns).encode("utf-8"))
            n += 1
    # gno after v1.8.1 reserves `cur` for the realm parameter; linediff on Onyx
    # predates that, so the mainnet copy renames its one local variable.
    ld = out / "p" / "linediff" / "linediff.gno"
    text = ld.read_text(encoding="utf-8")
    i = text.index("func longestRun(")
    j = text.index("\n}\n", i)
    ld.write_text(text[:i] + re.sub(r"\bcur\b", "run", text[i:j]) + text[j:], encoding="utf-8")
    if not separate:
        inline_linediff(out, ns)
    (out / "gnowork.toml").write_bytes((ROOT / "gnowork.toml").read_bytes())
    left = [p for p in out.rglob("*") if p.is_file() and OLD in p.read_text(encoding="utf-8")]
    if left:
        sys.exit(f"{OLD} still in: {', '.join(str(p) for p in left)}")
    print(f"{n} files written to {out} for gno.land/r/{ns}")


if __name__ == "__main__":
    main()
