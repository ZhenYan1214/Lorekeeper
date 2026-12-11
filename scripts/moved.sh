#!/bin/bash
# Replaces the pages of an older deployment with a notice that points to
# Lorekeeper. Deployed Gno code cannot be updated or removed, so readers who
# land on an old version are sent to the current one. Each page title changes
# too, so the old home page lists every page as moved.
#
# The project was called Commonplace before it was renamed Lorekeeper:
#   v1  gno.land/r/nym-zhenyan030/wiki      has a known sanitizer flaw
#   v2  gno.land/r/nym-zhenyan030/wiki/v2
#
# Usage:
#   bash scripts/moved.sh v1 [gnokey-key-name] [pages...]   # asks for your password per page
#   bash scripts/moved.sh v2 commonplace                     # every page of v2
#   PRINT=1 bash scripts/moved.sh v1                         # print the text, send nothing
set -euo pipefail
export PATH=$HOME/.local/go/bin:$HOME/go/bin:$PATH

VERSION=${1:-v1}
KEY=${2:-commonplace}
shift $(($# < 2 ? $# : 2))
PAGES=("$@")
NS=nym-zhenyan030
ROOT=$(cd "$(dirname "$0")/.." && pwd)
NEW=/r/$NS/lorekeeper
REMOTE=https://rpc.onyx.testnets.gno.land:443
CHAIN=onyx-1

case "$VERSION" in
v1)
  OLD=gno.land/r/$NS/wiki
  [ ${#PAGES[@]} -gt 0 ] || PAGES=(welcome interrealm-cheat-sheet common-errors onyx-onboarding gnoweb-tags)
  WARN="> [!CAUTION]
> This is the first deployment of this wiki, when it was called Commonplace. It is no longer maintained and has a known flaw: page text could carry a working transaction form past its filter. **Do not sign anything you reach from this version.**"
  ;;
v2)
  OLD=gno.land/r/$NS/wiki/v2
  if [ ${#PAGES[@]} -eq 0 ]; then
    # The 19 guides v2 was seeded with: every seed page except those added later.
    for f in "$ROOT"/seed/*.md; do
      s=$(basename "$f" .md)
      case "$s" in ai-context | r.* | p.*) ;; *) PAGES+=("$s") ;; esac
    done
  fi
  WARN="> [!NOTE]
> This is an older version of this wiki, from when it was called Commonplace. It is no longer updated."
  ;;
*)
  echo "usage: $0 v1|v2 [key] [pages...]" >&2
  exit 2
  ;;
esac

title() { # slug -> the page's current title in the new version, from seed/
  if [ -f "$ROOT/seed/$1.md" ]; then head -1 "$ROOT/seed/$1.md" | sed 's/^# //'; else echo "$1"; fi
}

body() { # slug
  cat <<EOT
# Moved to Lorekeeper: $(title "$1")

$WARN

This page now lives at **[$NEW:$1]($NEW:$1)**.

The whole wiki, with every page kept up to date, is at **[$NEW]($NEW)**.
EOT
}

for f in "${PAGES[@]}"; do
  echo "=== $f"
  if [ -n "${PRINT:-}" ]; then
    body "$f"
    echo
    continue
  fi
  gnokey maketx call -pkgpath "$OLD" -func Edit \
    -args "$f" -args "$(body "$f")" -args "Moved to Lorekeeper" \
    -gas-fee 1000000ugnot -gas-wanted 300000000 \
    -broadcast -chainid "$CHAIN" -remote "$REMOTE" "$KEY" || true
  sleep 3
done

[ -n "${PRINT:-}" ] || echo "Done: https://onyx.testnets.gno.land/r/$NS/${OLD#gno.land/r/$NS/}"
