#!/bin/bash
# Deploys Lorekeeper to Gno.land mainnet (gnoland-1) under your own address.
# Usage: bash scripts/deploy-mainnet.sh [gnokey-key-name]
#
# Gnome Tavern requires a mainnet deployment made with the same key that
# deployed the build on the Onyx testnet. On mainnet builders deploy under
# their address, gno.land/r/g1..., so this script:
#   1. reads the key's address and builds a copy of the packages and seed pages
#      for that namespace (scripts/build-mainnet.py -> dist/mainnet);
#   2. runs every test on that copy;
#   3. asks you to confirm, then submits lorekeeper (with linediff's code inside
#      it, so it imports nothing of ours) and p/linediff, which do not depend
#      on each other, and r/tips once lorekeeper is live.
#
# On mainnet a new package waits for an approver, often for hours, and realms
# wait longest (scripts/approval-times.py measures it). So this script never
# blocks on that: it submits what it can, prints where each package stands and
# exits. Run it again later; it skips what is already submitted. Deploy early.
# Mainnet GNOT is real: each package costs its gas fee plus a storage deposit
# of 100ugnot per stored byte (refunded only if the bytes are freed).
# Seeding the pages is a separate step; the script prints the command.
set -euo pipefail
export PATH=$HOME/.local/go/bin:$HOME/go/bin:/usr/local/go/bin:$PATH

KEY=${1:-commonplace}
REMOTE=https://rpc.gno.land:443
CHAIN=gnoland-1
ROOT=$(cd "$(dirname "$0")/.." && pwd)
OUT=$ROOT/dist/mainnet

ADDR=$(gnokey list | grep -E "^[0-9]+\. $KEY " | grep -o 'addr: g1[0-9a-z]*' | cut -d' ' -f2 || true)
if [ -z "$ADDR" ]; then
  echo "no key named $KEY in gnokey list" >&2
  exit 1
fi
NS=${NS:-$ADDR}
echo "Key $KEY, address $ADDR, namespace gno.land/r/$NS"

python3 "$ROOT/scripts/build-mainnet.py" "$NS" "$OUT"
echo "Running the tests on the mainnet copy..."
(cd "$OUT" && gno test ./... 2>&1 | tail -5)

status() { # pkgpath -> live | inert | absent
  gnokey query vm/qpkgmeta_json -data "$1" -remote "$REMOTE" 2>/dev/null |
    grep -o '"status":"[a-z]*"' | cut -d'"' -f4 || true
}

report() { # pkgpath -> prints its status; returns 0 if live
  local s
  s=$(status "$1")
  case "$s" in
    live) echo "  live:    $1"; return 0 ;;
    inert) echo "  waiting: $1 (submitted, waiting for a package approver)" ;;
    *) echo "  not on chain: $1" ;;
  esac
  return 1
}

submit() { # pkgpath dir
  local s
  s=$(status "$1")
  if [ "$s" = "live" ] || [ "$s" = "inert" ]; then
    echo "=== $1 already submitted ($s), skipping"
    return
  fi
  echo "=== Submitting $1"
  # The fee is gas-wanted / 1000 ugnot at the current price (1ugnot per 1000 gas), plus
  # a margin; it is charged in full. If the price has risen, the tx is refused before
  # it runs and costs nothing: raise -gas-fee and run the script again.
  # -max-deposit caps the storage deposit this package may lock.
  gnokey maketx addpkg \
    -pkgpath "$1" -pkgdir "$2" \
    -gas-fee 401000ugnot -gas-wanted 400000000 -max-deposit 30000000ugnot \
    -broadcast -chainid "$CHAIN" -remote "$REMOTE" \
    "$KEY"
}

echo
echo "About to deploy to MAINNET with real GNOT:"
echo "  gno.land/r/$NS/lorekeeper and gno.land/p/$NS/linediff now, gno.land/r/$NS/tips once lorekeeper is live"
echo "Mainnet paths are permanent. Each package costs about 0.4 GNOT in fees plus its storage deposit,"
echo "measured on a local chain: lorekeeper about 15.2 GNOT, linediff 2.3, tips 1.75."
echo "The deposit is taken when the approver enables the package, not now: keep that much"
echo "in this account until each package is live, or the approver cannot enable it."
echo "Writing the core pages afterwards takes roughly 35-40 GNOT more."
read -r -p "Type yes to continue: " ok
[ "$ok" = yes ] || { echo "Stopped."; exit 1; }

submit "gno.land/r/$NS/lorekeeper" "$OUT/r/lorekeeper"
submit "gno.land/p/$NS/linediff" "$OUT/p/linediff"
if [ "$(status "gno.land/r/$NS/lorekeeper")" = "live" ]; then
  submit "gno.land/r/$NS/tips" "$OUT/r/tips"
fi

echo
echo "Where each package stands:"
live=0
report "gno.land/r/$NS/lorekeeper" && live=1
report "gno.land/p/$NS/linediff" || true
report "gno.land/r/$NS/tips" || true
if [ "$live" = 0 ]; then
  echo
  echo "The wiki is not live yet. Run this script again later: it submits r/tips"
  echo "once lorekeeper is live, and then prints the commands to write the pages."
  echo "Waiting more than a few hours? Ask in #gnome-tavern-hackathon: https://discord.gg/gnoland"
  exit 0
fi
echo
echo "The wiki is live: https://gno.land/r/$NS/lorekeeper"
echo
echo "Next, write the pages. The core set (about 65 KB of text, roughly 35-40 GNOT of deposit):"
echo "  NS=$NS SEED_DIR=$OUT/seed bash scripts/seed.sh mainnet $KEY welcome ai-context common-errors onyx-field-report quick-start realm-security storing-data interrealm-cheat-sheet tokens upgrading-realms p.nt.avl.v0 r.$NS.lorekeeper"
echo "Or every page (about 150 KB, roughly 75-80 GNOT):"
echo "  NS=$NS SEED_DIR=$OUT/seed bash scripts/seed.sh mainnet $KEY"
echo "Then add these two lines at the top of the DoraHacks build's Details:"
echo "  Mainnet deployment link: https://gno.land/r/$NS/lorekeeper"
echo "  Mainnet realm or package path: gno.land/r/$NS/lorekeeper"
