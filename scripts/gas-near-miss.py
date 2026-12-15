#!/usr/bin/env python3
"""How much more gas did the transactions that ran out of gas really need?

Usage: python3 scripts/gas-near-miss.py [mainnet|onyx]

Reads every transaction from the chain's public indexer. For each one that
ran out of gas it looks for the same sender's next successful transaction
with the same message (same call, deploy path or transfer), and compares the
gas that one used with the gas the failed one asked for.

The failure message itself cannot answer this. "gas used (X) exceeds tx's gas
wanted (Y)" reports the meter at the moment it passed the limit, so X is
always just above Y, however much more the transaction needed. (An earlier
version of this script compared X with Y and so called almost every such
failure a near miss.)

The later success is a proxy: state may have changed between the two, and
gas varies from run to run. A failed transaction's fee is charged in full,
so the script also adds up those fees.

Prints aggregate numbers only, never an address or a realm path. Takes a few
minutes: it pages through every successful transaction.
"""
import collections
import json
import re
import statistics
import sys
import urllib.request

INDEXERS = {
    "mainnet": "https://indexer.gno.land/graphql/query",
    "onyx": "https://indexer.onyx.testnets.gno.land/graphql/query",
}
OOG = re.compile(r"gas used \((\d+)\) exceeds tx's gas wanted \((\d+)\)")
FIELDS = """block_height gas_wanted gas_used gas_fee { amount } response { log }
  messages { typeUrl value {
    ... on MsgCall { caller pkg_path func } ... on MsgAddPackage { creator package { path } }
    ... on MsgRun { caller } ... on BankMsgSend { from_address } } }"""


def transactions(url, success):
    """Every transaction with that outcome; the indexer caps one answer, so page by height."""
    out, after = [], 0
    while True:
        query = "{ getTransactions(where:{success:{eq:%s}, block_height:{gt:%d}}, limit: 1000000) { %s } }" % (
            "true" if success else "false", after, FIELDS)
        req = urllib.request.Request(url, data=json.dumps({"query": query}).encode(),
                                     headers={"content-type": "application/json"})
        with urllib.request.urlopen(req, timeout=600) as r:
            data = json.load(r)
        got = (data.get("data") or {}).get("getTransactions") or []
        errors = data.get("errors") or []
        ext = errors[0].get("extensions", {}) if errors else {}
        if ext.get("code") == "MAX_ELEMENTS_REACHED":
            after = ext["lastCompleteBlockHeight"]
            out += [t for t in got if t["block_height"] <= after]
            continue
        if errors:
            sys.exit("indexer error: %s" % errors)
        return out + got


def what(tx):
    """Who sent it and what it does: two transactions with the same key are the same action."""
    m = tx["messages"][0]
    v = m.get("value") or {}
    who = v.get("caller") or v.get("creator") or v.get("from_address")
    return who, m["typeUrl"], v.get("pkg_path") or (v.get("package") or {}).get("path"), v.get("func"), len(tx["messages"])


def main():
    chain = sys.argv[1] if len(sys.argv) > 1 else "mainnet"
    url = INDEXERS[chain]
    failed = transactions(url, False)
    succeeded = collections.defaultdict(list)
    for t in transactions(url, True):
        if t["gas_used"]:
            succeeded[what(t)].append((t["block_height"], t["gas_used"]))

    oog, ratios, fees, who, round_wanted = 0, [], 0, set(), 0
    for t in failed:
        m = OOG.search((t["response"] or {}).get("log") or "")
        if not m:
            continue
        oog += 1
        wanted = int(m.group(2))
        fees += int((t.get("gas_fee") or {}).get("amount") or 0)
        who.add(what(t)[0])
        if wanted % 10000 == 0:
            round_wanted += 1
        later = [used for height, used in sorted(succeeded.get(what(t), [])) if height >= t["block_height"]]
        if later:
            ratios.append(later[0] / wanted)

    print("%s: %d failed transactions, %d of them out of gas (%.0f%%), from %d addresses" %
          (chain, len(failed), oog, 100.0 * oog / max(len(failed), 1), len(who)))
    print("  fees charged for the out-of-gas failures: %.2f GNOT" % (fees / 1e6))
    print("  gas wanted was a round number (a multiple of 10,000): %d of %d" % (round_wanted, oog))
    print("  followed by a success of the same action by the same sender: %d of %d" % (len(ratios), oog))
    if ratios:
        for limit, label in ((1.05, "less than 5% more"), (1.25, "less than 25% more"), (2.0, "less than twice")):
            n = sum(1 for r in ratios if r < limit)
            print("    the success used %-19s than the failure asked for: %d (%.0f%%)" % (label, n, 100.0 * n / len(ratios)))
        print("    median: %.2f times the gas the failure asked for" % statistics.median(ratios))
    return 0


if __name__ == "__main__":
    sys.exit(main())
