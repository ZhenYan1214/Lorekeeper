"""Compiles and tests every complete Gno example in seed/.

Usage: python3 scripts/check-code.py [workdir]

A code block counts as an example when it starts with a `package` line (after
optional comments). Each page gets its own workspace, since two pages may both
show a realm called `counter`:

- a realm block becomes gno.land/r/you123/<package>, or gno.land/r/you123/<dir>
  when the line before it names the file, like `app/v2/app.gno`
- a block in package <x>_test, or one that declares func Test..., is a test
  file next to realm <x>
- a block that starts with "// PKGPATH:" is a filetest of the realm before it
- a block in package main is a MsgRun script: it runs as a filetest next to
  the realm it imports, the way MsgRun runs it

A page that imports gno.land/r/you123/counter without defining it gets the
counter from quick-start. Then `gno lint` and `gno test` run on the workspace.
Needs gno v1.8.1 on PATH.
"""

import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = pathlib.Path(__file__).resolve().parent.parent
SEED = ROOT / "seed"
BLOCK = re.compile(r"^```(?:go|gno)\n(.*?)^```", re.S | re.M)
PKG = re.compile(r"^\s*(?:(?://[^\n]*)?\n\s*)*package (\w+)")
NS = "gno.land/r/you123/"


HINT = re.compile(r"`((?:[a-z0-9_]+/)+)[a-z0-9_]+\.gno`")


def blocks(md):
    """Yields (package, body, folder): folder comes from a file name like
    `app/v2/app.gno` on the line before the block, or is None."""
    for m in BLOCK.finditer(md):
        body = m.group(1)
        pm = PKG.match(body)
        if pm:
            before = md[:m.start()].rstrip().rsplit("\n", 1)[-1]
            h = HINT.search(before)
            yield pm.group(1), body, (h.group(1).rstrip("/") if h else None)


def build(page, md, base, fixture):
    w = base / page
    w.mkdir(parents=True)
    (w / "gnowork.toml").write_text("")
    realms, last, n = set(), None, 0

    def realm_dir(name):
        d = w / "r" / "you123" / name
        if not d.exists():
            d.mkdir(parents=True)
            (d / "gnomod.toml").write_text(f'module = "{NS}{name}"\ngno = "0.9"\n')
        return d

    for pkg, body, folder in blocks(md):
        n += 1
        if body.lstrip().startswith("// PKGPATH:"):
            d = realm_dir(last) / "filetests"
            d.mkdir(exist_ok=True)
            (d / f"z{n}_filetest.gno").write_text(body)
        elif pkg == "main":
            # Run it the way MsgRun would: as a realm whose main(cur realm)
            # calls the realm it imports, so as a filetest next to that realm.
            target = (re.findall(r'"gno\.land/r/you123/(\w+)"', body) or ["scripts"])[0]
            d = realm_dir(target) / "filetests"
            d.mkdir(exist_ok=True)
            script = body.replace("package main", "package runscript", 1)
            (d / f"z{n}_filetest.gno").write_text(f"// PKGPATH: {NS}runscript\n{script}")
        elif pkg.endswith("_test"):
            (realm_dir(folder or pkg[:-5]) / f"z{n}_x_test.gno").write_text(body)
        elif "func Test" in body:
            (realm_dir(folder or pkg) / f"z{n}_test.gno").write_text(body)
        else:
            (realm_dir(folder or pkg) / f"{pkg}.gno").write_text(body)
            realms.add(folder or pkg)
            last = folder or pkg
    for name in set(re.findall(r'"gno\.land/r/you123/(\w+)"', md)) - realms:
        if name == "counter" and fixture:
            (realm_dir("counter") / "counter.gno").write_text(fixture)
    return w, n


def run(cmd, cwd):
    p = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)
    return p.returncode, (p.stdout + p.stderr).strip()


def main():
    base = pathlib.Path(sys.argv[1]) if len(sys.argv) > 1 else pathlib.Path(tempfile.mkdtemp())
    if base.exists():
        shutil.rmtree(base)
    qs = (SEED / "quick-start.md").read_text(encoding="utf-8")
    fixture = next((b for p, b, _ in blocks(qs) if p == "counter" and "func Test" not in b), None)
    bad = total = 0
    for f in sorted(SEED.glob("*.md")):
        md = f.read_text(encoding="utf-8")
        if not any(True for _ in blocks(md)):
            continue
        w, n = build(f.stem, md, base, fixture)
        total += n
        problems = []
        code, out = run(["gno", "lint", "./..."], w)
        if code:
            problems.append("lint:\n" + out)
        if (w / "r").exists():
            code, out = run(["gno", "test", "./r/..."], w)
            if code:
                problems.append("test:\n" + out)
        if problems:
            bad += 1
            print(f"FAIL {f.stem} ({n} examples)")
            for p in problems:
                print("    " + p.replace("\n", "\n    ")[:3000])
        else:
            print(f"ok   {f.stem} ({n} examples)")
    print(f"\n{total} examples, {bad} pages with problems")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())
