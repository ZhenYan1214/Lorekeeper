package poll

import (
	"chain"
	"chain/runtime"

	"gno.land/p/nt/avl"
)

var (
	deployHeight = runtime.ChainHeight()
	voters       avl.Tree
	yes, no      int
)

// Vote casts a "yes" or "no" vote. One vote per address, within 100 blocks of deployment.
func Vote(cur realm, option string) {
	if option != "yes" && option != "no" {
		panic(`option must be "yes" or "no"`)
	}
	if runtime.ChainHeight() > deployHeight+100 {
		panic("voting is closed")
	}
	voter := runtime.PreviousRealm().Address()
	if voters.Has(voter.String()) {
		panic("address has already voted")
	}
	voters.Set(voter.String(), true)
	if option == "yes" {
		yes++
	} else {
		no++
	}
	chain.Emit("Voted", "option", option, "voter", voter.String())
}

// Tally returns (yes, no).
func Tally() (int, int) {
	return yes, no
}
