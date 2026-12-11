#!/bin/bash
# The check tool the agents were given in run 2: type-check one task, then run
# the agent's OWN tests (not the hidden ones). Every call is logged.
# Usage: OUT=<answers dir> LOGS=<log dir> bash check.sh <label> <task>
# Answers are read from $OUT/<label>/<task>/*.gno.
# Run 1 used the same script without the "gno lint" step. "gno test" on a
# folder with no *_test.gno file compiles nothing and succeeds, so every check
# in run 1 said OK.
export PATH=$HOME/go/bin:/usr/local/go/bin:$PATH GNOROOT=${GNOROOT:-$HOME/gno-src}
T=$(cd "$(dirname "$0")" && pwd)/tests
OUT=${OUT:?set OUT to the answers folder}; LOGS=${LOGS:?set LOGS to a log folder}
L=$1; K=$2
case "$K" in bank|todo|auction|faucet|relay) ;; *) echo "unknown task $K"; exit 2;; esac
W=$(mktemp -d); touch "$W/gnowork.toml"; mkdir -p "$W/r/exp2/$K" "$W/r/exp2/counterlib" "$LOGS"
cp "$T/$K/gnomod.toml" "$W/r/exp2/$K/"
cp "$T/counterlib/"* "$W/r/exp2/counterlib/"
cp "$OUT/$L/$K/"*.gno "$W/r/exp2/$K/" 2>/dev/null || { echo "no files in $OUT/$L/$K"; exit 2; }
out=$(cd "$W" && gno lint "./r/exp2/$K" 2>&1)
code=$?
if [ $code -eq 0 ]; then
  out="$out"$'\n'"$(cd "$W" && gno test "./r/exp2/$K" 2>&1)"
  code=$?
fi
echo "$out" | grep -v "^\s*$" | head -40
if [ $code -eq 0 ]; then r=OK; else r=FAIL; fi
echo "$(date +%s) $K $r" >> "$LOGS/$L.log"
echo "== check result: $r"
rm -rf "$W"
