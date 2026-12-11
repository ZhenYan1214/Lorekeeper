#!/bin/bash
# Grades one set of answers against the hidden tests.
# Usage: bash experiment/run.sh experiment/results/C-sonnet
# Each task folder in tests/ holds the hidden test, a reference answer that
# passes it, and gnomod.toml. The answer under test replaces the reference.
set -u
HERE=$(cd "$(dirname "$0")" && pwd)
ANS=$(cd "$1" && pwd)
W=$(mktemp -d); touch "$W/gnowork.toml"; mkdir -p "$W/r/exp"
pass=0
for t in counter guestbook tipjar poll registry; do
  mkdir -p "$W/r/exp/$t"
  cp "$HERE/tests/$t/gnomod.toml" "$HERE/tests/$t/"*_test.gno "$W/r/exp/$t/"
  cp "$ANS/$t/"*.gno "$W/r/exp/$t/" 2>/dev/null
  out=$(cd "$W" && gno test "./r/exp/$t" 2>&1)
  if echo "$out" | grep -q "^ok"; then
    echo "PASS $t"; pass=$((pass + 1))
  else
    echo "FAIL $t"; echo "$out" | grep -E "error|Error|not available|undefined|mismatch" | head -2 | sed 's/^/    /'
  fi
done
echo "$pass/5 $(basename "$ANS")"
rm -rf "$W"
