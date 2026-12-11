#!/bin/bash
# Grades one set of answers against the hidden tests.
# Usage: bash experiment/round2/run.sh experiment/round2/results/with-compiler/C-sonnet
set -u
export PATH=$HOME/go/bin:/usr/local/go/bin:$PATH GNOROOT=${GNOROOT:-$HOME/gno-src}
HERE=$(cd "$(dirname "$0")" && pwd)
ANS=$(cd "$1" && pwd)
W=$(mktemp -d); touch "$W/gnowork.toml"; mkdir -p "$W/r/exp2/counterlib"
cp "$HERE/tests/counterlib/"* "$W/r/exp2/counterlib/"
pass=0
for t in bank todo auction faucet relay; do
  mkdir -p "$W/r/exp2/$t"
  cp "$HERE/tests/$t/gnomod.toml" "$HERE/tests/$t/"*_test.gno "$W/r/exp2/$t/"
  cp "$ANS/$t/$t.gno" "$W/r/exp2/$t/" 2>/dev/null
  out=$(cd "$W" && gno test "./r/exp2/$t" 2>&1)
  if echo "$out" | grep -q "^ok"; then
    echo "PASS $t"; pass=$((pass + 1))
  else
    echo "FAIL $t"; echo "$out" | grep -E "error|Error|panic|undefined|mismatch|expected" | head -2 | sed 's/^/    /'
  fi
done
echo "$pass/5 $(basename "$ANS")"
rm -rf "$W"
