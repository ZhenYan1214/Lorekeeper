#!/bin/bash
# Writes the pages in seed/ to the wiki, one Edit transaction per page.
# Usage:
#   bash scripts/seed.sh onyx [gnokey-key-name]   # every page in seed/; asks for your password per page
#   bash scripts/seed.sh local                    # gnodev's dev account, no password
#   bash scripts/seed.sh onyx commonplace welcome # only the pages named
# Safe to re-run: unchanged pages fail in simulation with "no changes" and cost nothing.
set -euo pipefail
export PATH=$HOME/.local/go/bin:$HOME/go/bin:$PATH

TARGET=${1:-local}
KEY=${2:-commonplace}
shift $(($# < 2 ? $# : 2))
PAGES=("$@")
NS=nym-zhenyan030
PKG=gno.land/r/$NS/wiki/v2
ROOT=$(cd "$(dirname "$0")/.." && pwd)
if [ ${#PAGES[@]} -eq 0 ]; then
  # Every page in seed/, welcome first.
  PAGES=(welcome)
  for f in "$ROOT"/seed/*.md; do
    s=$(basename "$f" .md)
    [ "$s" = welcome ] || PAGES+=("$s")
  done
fi

case "$TARGET" in
onyx)
  REMOTE=https://rpc.onyx.testnets.gno.land:443
  CHAIN=onyx-1
  SIGN=("$KEY")
  ;;
local)
  REMOTE=127.0.0.1:26657
  CHAIN=dev
  # gnodev's public default dev account, in a throwaway keybase.
  H=/tmp/cp-devkeys
  if ! gnokey list -home $H 2>/dev/null | grep -q devtest; then
    printf '%s\n\n\n' "source bonus chronic canvas draft south burst lottery vacant surface solve popular case indicate oppose farm nothing bullet exhibit title speed wink action roast" |
      gnokey add devtest -recover -insecure-password-stdin -home $H >/dev/null 2>&1
  fi
  SIGN=(-insecure-password-stdin -home $H devtest)
  ;;
*)
  echo "usage: $0 onyx|local [key]" >&2
  exit 2
  ;;
esac

# A page whose text is already current fails with "no changes" during
# simulation, before anything is broadcast, so re-running costs nothing.
for f in "${PAGES[@]}"; do
  if [ ! -f "$ROOT/seed/$f.md" ]; then
    echo "no such page: seed/$f.md" >&2
    exit 2
  fi
  body=$(cat "$ROOT/seed/$f.md")
  echo "=== $f"
  run=(gnokey maketx call -pkgpath "$PKG" -func Edit
    -args "$f" -args "$body" -args "seed: $f"
    -gas-fee 1000000ugnot -gas-wanted 500000000
    -broadcast -chainid "$CHAIN" -remote "$REMOTE" "${SIGN[@]}")
  if [ "$TARGET" = local ]; then
    printf '\n' | "${run[@]}" 2>&1 | grep -E "OK!|GAS USED|no changes|Data:" | head -3 || true
  else
    "${run[@]}" || true # unfiltered, so the password prompt shows
  fi
  sleep 3
done

echo
case "$TARGET" in
onyx) echo "Done: https://onyx.testnets.gno.land/r/$NS/wiki/v2" ;;
local) echo "Done: http://127.0.0.1:8888/r/$NS/wiki/v2" ;;
esac
