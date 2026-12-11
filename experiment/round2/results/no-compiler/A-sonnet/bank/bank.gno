package bank

import (
	"chain"
	"chain/banker"
	"chain/runtime"
)

var balances = map[address]int64{}

func Deposit(cur realm) {
	caller := runtime.PreviousRealm().Address()
	sent := banker.OriginSend()
	amt := sent.AmountOf("ugnot")
	if amt <= 0 {
		panic("no ugnot sent")
	}
	balances[caller] += amt
}

func Balance(addr address) int64 {
	return balances[addr]
}

func Withdraw(cur realm, amount int64) {
	if amount <= 0 {
		panic("amount must be positive")
	}
	caller := runtime.PreviousRealm().Address()
	if amount > balances[caller] {
		panic("insufficient balance")
	}
	balances[caller] -= amount
	b := banker.NewBanker(banker.BankerTypeRealmSend)
	b.SendCoins(runtime.CurrentRealm().Address(), caller, chain.NewCoins(chain.NewCoin("ugnot", amount)))
}
