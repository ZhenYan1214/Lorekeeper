#!/usr/bin/env python3
"""How long new packages wait for an approver, on mainnet or Onyx.

  python3 scripts/approval-times.py            # mainnet (gnoland-1)
  python3 scripts/approval-times.py onyx
  python3 scripts/approval-times.py mainnet 30000   # only the last 30000 blocks

Both chains store a new package as "inert" and run it only after an approver
sends MsgEnablePackage. This script reads every successful MsgAddPackage and
MsgEnablePackage from the chain's indexer and prints, for /p/ and /r/
separately: how many were submitted in the window, how many are live, how
long those took, and how long the rest have been waiting. Times come from
the block timestamps at both ends of the window. Counts only, no names.
"""
import json
import statistics
import sys
import urllib.request

CHAINS = {
    "mainnet": ("https://indexer.gno.land/graphql/query", "https://rpc.gno.land:443"),
    "onyx": ("https://indexer.onyx.testnets.gno.land/graphql/query",
             "https://rpc.onyx.testnets.gno.land:443"),
}


def post(url, query):
    req = urllib.request.Request(url, data=json.dumps({"query": query}).encode(),
                                 headers={"content-type": "application/json"})
    with urllib.request.urlopen(req, timeout=600) as r:
        data = json.load(r)
    if "errors" in data:
        sys.exit("indexer error: %s" % data["errors"])
    return data["data"]["getTransactions"]


def block_time(rpc, height):
    import datetime
    with urllib.request.urlopen("%s/block?height=%d" % (rpc, height), timeout=60) as r:
        t = json.load(r)["result"]["block"]["header"]["time"]
    return datetime.datetime.fromisoformat(t[:26].rstrip("Z") + "+00:00")


def hours(blocks, spb):
    return "%.1f h" % (blocks * spb / 3600)


def main():
    chain = sys.argv[1] if len(sys.argv) > 1 else "mainnet"
    window = int(sys.argv[2]) if len(sys.argv) > 2 else 30000
    idx, rpc = CHAINS[chain]
    added, enabled = {}, {}
    for t in post(idx, "{ getTransactions(where:{success:{eq:true}, messages:{value:{MsgAddPackage:{}}}},"
                       " limit: 1000000) { block_height messages { value { ... on MsgAddPackage"
                       " { package { path } } } } } }"):
        for m in t["messages"]:
            v = m["value"] or {}
            if v.get("package") and t["block_height"] > 0:
                added[v["package"]["path"]] = t["block_height"]
    for t in post(idx, "{ getTransactions(where:{success:{eq:true}, messages:{value:{MsgEnablePackage:{}}}},"
                       " limit: 1000000) { block_height messages { value { ... on MsgEnablePackage"
                       " { pkg_path } } } } }"):
        for m in t["messages"]:
            p = (m["value"] or {}).get("pkg_path")
            if p:
                enabled.setdefault(p, t["block_height"])
    tip = max(list(added.values()) + list(enabled.values()))
    start = tip - window
    t0, t1 = block_time(rpc, start), block_time(rpc, tip)
    spb = (t1 - t0).total_seconds() / window
    print("%s, blocks %d-%d (%s to %s UTC), %.2f s per block" % (
        chain, start, tip, t0.strftime("%m-%d %H:%M"), t1.strftime("%m-%d %H:%M"), spb))
    recent = [h for p, h in enabled.items() if h >= start]
    print("Approvals in the window: %d, about %.1f per hour" % (len(recent), len(recent) / (window * spb / 3600)))
    for kind in ("/p/", "/r/"):
        paths = [p for p, h in added.items() if kind in p and h >= start]
        done = sorted(enabled[p] - added[p] for p in paths if p in enabled)
        wait = sorted(tip - added[p] for p in paths if p not in enabled)
        print("\n%s submitted in the window: %d" % (kind, len(paths)))
        if done:
            print("  live: %d, waited median %s, longest %s" % (
                len(done), hours(statistics.median(done), spb), hours(done[-1], spb)))
        if wait:
            print("  still waiting: %d, for median %s so far, longest %s" % (
                len(wait), hours(statistics.median(wait), spb), hours(wait[-1], spb)))


if __name__ == "__main__":
    main()
