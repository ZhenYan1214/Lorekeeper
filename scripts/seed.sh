#!/bin/bash
# Writes the pages in seed/ to the wiki, one Edit transaction per page.
# Usage:
#   bash scripts/seed.sh onyx [gnokey-key-name]   # every page in seed/; asks for your password per page
#   bash scripts/seed.sh local                    # gnodev's dev account, no password
#   bash scripts/seed.sh onyx commonplace welcome # only the pages named
#   NS=g1... SEED_DIR=dist/mainnet/seed bash scripts/seed.sh mainnet commonplace [pages]
#                                                 # mainnet, from scripts/deploy-mainnet.sh
# Safe to re-run: unchanged pages fail in simulation with "no changes" and cost nothing.
set -euo pipefail
export PATH=$HOME/.local/go/bin:$HOME/go/bin:$PATH

TARGET=${1:-local}
KEY=${2:-commonplace}
shift $(($# < 2 ? $# : 2))
PAGES=("$@")
NS=${NS:-nym-zhenyan030}
PKG=gno.land/r/$NS/lorekeeper
ROOT=$(cd "$(dirname "$0")/.." && pwd)
SEED_DIR=${SEED_DIR:-$ROOT/seed}
if [ ${#PAGES[@]} -eq 0 ]; then
  # Every page in seed/, welcome first.
  PAGES=(welcome)
  for f in "$SEED_DIR"/*.md; do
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
mainnet)
  REMOTE=https://rpc.gno.land:443
  CHAIN=gnoland-1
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
  echo "usage: $0 onyx|mainnet|local [key] [pages]" >&2
  exit 2
  ;;
esac

# tm2 charges the whole fee, used or not, so the gas wanted is sized to the
# largest seed page (about 220M gas on gnodev) with a margin, and the fee to
# Onyx's minimum price of 1ugnot per 1000 gas. Each page also locks a storage
# deposit of about 2-3 GNOT (100ugnot per byte), refunded if the bytes are
# ever freed; -max-deposit stops a page that would lock more than 10 GNOT (the first page
# also creates the indexes: about 5.6 GNOT).
EDIT_GAS=${EDIT_GAS:-400000000}
EDIT_FEE=${EDIT_FEE:-400000ugnot}
CLAIM_GAS=${CLAIM_GAS:-100000000}
CLAIM_FEE=${CLAIM_FEE:-100000ugnot}
MAX_DEPOSIT=${MAX_DEPOSIT:-10000000ugnot}

# A page whose text is already current fails with "no changes" during
# simulation, before anything is broadcast, so re-running costs nothing.
for f in "${PAGES[@]}"; do
  if [ ! -f "$SEED_DIR/$f.md" ]; then
    echo "no such page: $SEED_DIR/$f.md" >&2
    exit 2
  fi
  body=$(tr -d '\r' <"$SEED_DIR/$f.md") # CRLF from Windows editors must not reach the chain
  echo "=== $f"
  run=(gnokey maketx call -pkgpath "$PKG" -func Edit
    -args "$f" -args "$body" -args "seed: $f"
    -gas-fee "$EDIT_FEE" -gas-wanted "$EDIT_GAS" -max-deposit "$MAX_DEPOSIT"
    -broadcast -chainid "$CHAIN" -remote "$REMOTE" "${SIGN[@]}")
  if [ "$TARGET" = local ]; then
    printf '\n' | "${run[@]}" 2>&1 | grep -E "OK!|GAS USED|no changes|Data:" | head -3 || true
  else
    "${run[@]}" || true # unfiltered, so the password prompt shows
  fi
  sleep 3
done

# On Onyx and mainnet, claim the docs pages of this project's own realms: the key owns
# the namespace, so the pages show "Maintained by" instead of "Not claimed".
# Claiming twice fails in simulation and costs nothing.
if [ "$TARGET" != local ] && [ -z "${NOCLAIM:-}" ]; then
  for path in "gno.land/r/$NS/lorekeeper" "gno.land/r/$NS/tips" "gno.land/p/$NS/linediff"; do
    echo "=== Claim $path"
    gnokey maketx call -pkgpath "$PKG" -func Claim -args "$path" \
      -gas-fee "$CLAIM_FEE" -gas-wanted "$CLAIM_GAS" \
      -broadcast -chainid "$CHAIN" -remote "$REMOTE" "${SIGN[@]}" || true
    sleep 3
  done
fi

echo
case "$TARGET" in
onyx) echo "Done: https://onyx.testnets.gno.land/r/$NS/lorekeeper" ;;
mainnet) echo "Done: https://gno.land/r/$NS/lorekeeper" ;;
local) echo "Done: http://127.0.0.1:8888/r/$NS/lorekeeper" ;;
esac
