#!/bin/bash
# Replaces the pages of the first deployment (gno.land/r/<ns>/wiki) with a
# notice that points to wiki/v2. The first deployment cannot be updated or
# removed, and its sanitizer has a known flaw, so readers who land there
# should be sent to v2. Each page title changes too, so the old home page
# lists every page as moved.
#
# Usage:
#   bash scripts/v1-moved.sh [gnokey-key-name] [pages...]   # asks for your password per page
#   bash scripts/v1-moved.sh commonplace welcome            # only the pages named
#   PRINT=1 bash scripts/v1-moved.sh                        # print the text, send nothing
set -euo pipefail
export PATH=$HOME/.local/go/bin:$HOME/go/bin:$PATH

KEY=${1:-commonplace}
shift $(($# < 1 ? $# : 1))
PAGES=("$@")
if [ ${#PAGES[@]} -eq 0 ]; then
  PAGES=(welcome interrealm-cheat-sheet common-errors onyx-onboarding gnoweb-tags)
fi
NS=nym-zhenyan030
OLD=gno.land/r/$NS/wiki
NEW=/r/$NS/wiki/v2
REMOTE=https://rpc.onyx.testnets.gno.land:443
CHAIN=onyx-1

title() {
  case "$1" in
  welcome) echo "Welcome to Commonplace" ;;
  interrealm-cheat-sheet) echo "Interrealm v2 cheat sheet" ;;
  common-errors) echo "Common Gno errors and fixes" ;;
  onyx-onboarding) echo "Onyx testnet onboarding" ;;
  gnoweb-tags) echo "gnoweb Markdown guide" ;;
  *) echo "$1" ;;
  esac
}

body() { # slug
  cat <<EOF
# Moved to v2: $(title "$1")

> [!CAUTION]
> This is the first deployment of Commonplace. It is no longer maintained and has a known flaw: page text could carry a working transaction form past its filter. **Do not sign anything you reach from this version.**

This page now lives at **[$NEW:$1]($NEW:$1)**.

The whole wiki, with the fix and every page, is at **[$NEW]($NEW)**.
EOF
}

for f in "${PAGES[@]}"; do
  echo "=== $f"
  if [ -n "${PRINT:-}" ]; then
    body "$f"
    echo
    continue
  fi
  gnokey maketx call -pkgpath "$OLD" -func Edit \
    -args "$f" -args "$(body "$f")" -args "Moved to wiki/v2" \
    -gas-fee 1000000ugnot -gas-wanted 300000000 \
    -broadcast -chainid "$CHAIN" -remote "$REMOTE" "$KEY" || true
  sleep 3
done

[ -n "${PRINT:-}" ] || echo "Done: https://onyx.testnets.gno.land/r/$NS/wiki"
