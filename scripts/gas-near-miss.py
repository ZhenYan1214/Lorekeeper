#!/usr/bin/env python3
"""How many failed transactions ran out of gas by a sliver?

Usage: python3 scripts/gas-near-miss.py [mainnet|onyx]

Reads every failed transaction from the chain's public indexer and, for those
that ran out of gas, compares the gas used with the gas wanted. A failure that
missed by less than 5% was almost certainly sent with a simulated gas figure
and no margin: the official gas guide asks for 5%. The fee of a failed
transaction is charged in full, so the script also adds up what those fees cost.

Prints aggregate numbers only, never an address or a realm path.
"""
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


def gql(url, query):
    req = urllib.request.Request(url, data=json.dumps({"query": query}).encode(),
                                 headers={"content-type": "application/json"})
    with urllib.request.urlopen(req, timeout=600) as r:
        data = json.load(r)
    if "errors" in data:
        sys.exit("indexer error: %s" % data["errors"])
    return data["data"]


def sender(msg):
    v = msg.get("value") or {}
    return v.get("caller") or v.get("creator") or v.get("from_address")


def main():
    chain = sys.argv[1] if len(sys.argv) > 1 else "mainnet"
    url = INDEXERS[chain]
    height = gql(url, "{ latestBlockHeight }")["latestBlockHeight"]
    txs = gql(url, """{ getTransactions(where:{success:{eq:false}}, limit: 1000000) {
        gas_fee { amount } response { log }
        messages { typeUrl value {
          ... on MsgCall { caller } ... on MsgAddPackage { creator }
          ... on MsgRun { caller } ... on BankMsgSend { from_address } } } } }""")["getTransactions"]
    oog, near, sliver, who, sends, fees, short = 0, 0, 0, set(), 0, 0, []
    for t in txs:
        m = OOG.search((t["response"] or {}).get("log") or "")
        if not m:
            continue
        used, wanted = int(m.group(1)), int(m.group(2))
        oog += 1
        if (used - wanted) / wanted >= 0.05:
            continue
        near += 1
        short.append(used - wanted)
        fees += int((t.get("gas_fee") or {}).get("amount") or 0)
        who.add(sender(t["messages"][0]))
        if t["messages"][0]["typeUrl"] == "send":
            sends += 1
        if (used - wanted) / wanted < 0.001:
            sliver += 1
    print("%s, indexer at block %d" % (chain, height))
    print("Failed transactions: %d" % len(txs))
    print("Out of gas: %d" % oog)
    print("  short by less than 5%%: %d (%.0f%% of all failures), from %d addresses" %
          (near, 100.0 * near / max(len(txs), 1), len(who)))
    print("  short by less than 0.1%%: %d" % sliver)
    print("  plain GNOT transfers among them: %d" % sends)
    if short:
        print("  gas short: median %d, max %d" % (statistics.median(short), max(short)))
    print("  fees charged for those failures: %.2f GNOT" % (fees / 1e6))
    return 0


if __name__ == "__main__":
    sys.exit(main())
