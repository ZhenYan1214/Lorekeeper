#!/bin/bash
# Deploys Lorekeeper to the Onyx testnet (onyx-1).
# Usage: bash scripts/deploy-onyx.sh [gnokey-key-name]
# You will be asked for your key's password once per package.
#
# Onyx runs the "inert" code-submission policy: a new package is stored but not
# active until the chain's package approver enables it, usually within a
# minute. The wiki imports linediff and tips imports the wiki, so each is
# submitted only once the one it imports is live. Safe to re-run: packages
# already on chain are skipped.
set -euo pipefail
export PATH=$HOME/.local/go/bin:$HOME/go/bin:$PATH

KEY=${1:-commonplace}
NS=nym-zhenyan030
REMOTE=https://rpc.onyx.testnets.gno.land:443
CHAIN=onyx-1
ROOT=$(cd "$(dirname "$0")/.." && pwd)

status() { # pkgpath -> live | inert | absent
  gnokey query vm/qpkgmeta_json -data "$1" -remote "$REMOTE" 2>/dev/null |
    grep -o '"status":"[a-z]*"' | cut -d'"' -f4 || true
}

wait_live() { # pkgpath
  for i in $(seq 1 30); do
    s=$(status "$1")
    if [ "$s" = "live" ]; then
      echo "$1 is live."
      return 0
    fi
    echo "  $1: ${s:-unknown}, waiting for the approver... ($i/30)"
    sleep 10
  done
  echo "$1 is still not live after 5 minutes. Ask on Discord: https://discord.com/invite/gnoland" >&2
  exit 1
}

deploy() { # pkgpath dir
  echo
  s=$(status "$1")
  if [ "$s" = "live" ] || [ "$s" = "inert" ]; then
    echo "=== $1 already submitted ($s), skipping"
  else
    echo "=== Deploying $1"
    # Onyx's minimum gas price is 1ugnot per 1000 gas; 1 GNOT covers 1B gas
    # with room to spare. The wiki takes about 240M gas on a gno 1.9 chain.
    # The storage deposit is charged on top (about 14.5 GNOT for the wiki).
    gnokey maketx addpkg \
      -pkgpath "$1" -pkgdir "$2" \
      -gas-fee 1000000ugnot -gas-wanted 400000000 \
      -broadcast -chainid "$CHAIN" -remote "$REMOTE" \
      "$KEY"
  fi
  wait_live "$1"
}

# Each package imports the one before it, so each must be live first.
# Deployed code cannot be changed: refuse to send files with Windows line endings.
if grep -lI $'\r' "$ROOT"/p/linediff/* "$ROOT"/r/lorekeeper/* "$ROOT"/r/tips/*; then
  echo "These files have CRLF line endings. Fix with: sed -i 's/\r\$//' <file>" >&2
  exit 1
fi

deploy "gno.land/p/$NS/linediff" "$ROOT/p/linediff"
deploy "gno.land/r/$NS/lorekeeper" "$ROOT/r/lorekeeper"
deploy "gno.land/r/$NS/tips" "$ROOT/r/tips"

echo
echo "Done: https://onyx.testnets.gno.land/r/$NS/lorekeeper"
echo "      https://onyx.testnets.gno.land/r/$NS/tips"
