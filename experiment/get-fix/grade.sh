#!/bin/bash
# Usage: bash grade.sh <answers-dir>   (grades bank, todo, faucet against round 2's hidden tests)
export PATH=$HOME/go/bin:/usr/local/go/bin:$PATH GNOROOT=$HOME/gno-src
T=/mnt/c/Users/Zhenyan/Desktop/gnome/Commonplace/experiment/round2/tests
ANS=$(cd "$1" && pwd)
pass=0; getbug=0
for t in bank todo faucet; do
  W=$(mktemp -d); touch "$W/gnowork.toml"; mkdir -p "$W/r/exp2/$t"
  cp "$T/$t/gnomod.toml" "$T/$t/"*_test.gno "$W/r/exp2/$t/"
  cp "$ANS/$t/$t.gno" "$W/r/exp2/$t/" 2>/dev/null || { echo "MISSING $t"; rm -rf "$W"; continue; }
  lintall=$(cd "$W" && gno lint "./r/exp2/$t" 2>&1)
  g=$(echo "$lintall" | grep -c "Get returns 1 value")
  [ "$g" -gt 0 ] && getbug=$((getbug+1))
  lint=$(echo "$lintall" | grep -v "^$" | head -3)
  out=$(cd "$W" && gno test "./r/exp2/$t" 2>&1)
  if echo "$out" | grep -q "^ok"; then r=PASS; pass=$((pass+1)); else r=FAIL; fi
  echo "$r $t  two-value-Get-errors=$g"
  [ "$r" = FAIL ] && echo "$lint$out" | grep -E "error|Error|panic|undefined|mismatch|expected" | head -2 | sed 's/^/    /'
  rm -rf "$W"
done
echo "$pass/3 passed, $getbug/3 tasks with v, ok := tree.Get  $(basename "$ANS")"
