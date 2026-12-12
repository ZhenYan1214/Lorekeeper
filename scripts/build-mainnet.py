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


def main():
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
    (out / "gnowork.toml").write_bytes((ROOT / "gnowork.toml").read_bytes())
    left = [p for p in out.rglob("*") if p.is_file() and OLD in p.read_text(encoding="utf-8")]
    if left:
        sys.exit(f"{OLD} still in: {', '.join(str(p) for p in left)}")
    print(f"{n} files written to {out} for gno.land/r/{ns}")


if __name__ == "__main__":
    main()
