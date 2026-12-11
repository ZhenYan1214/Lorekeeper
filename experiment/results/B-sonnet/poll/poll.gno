package poll

import (
	"chain"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

var (
	deployHeight int64
	yes, no      int
	voters       avl.Tree // address string -> bool
)

func init() {
	deployHeight = runtime.ChainHeight()
}

// Vote casts a "yes" or "no" vote; one per address, within 100 blocks of deployment.
func Vote(cur realm, option string) {
	if option != "yes" && option != "no" {
		panic("option must be yes or no")
	}
	if runtime.ChainHeight() > deployHeight+100 {
		panic("voting is closed")
	}
	voter := cur.Previous().Address()
	if voters.Has(voter.String()) {
		panic("already voted")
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
