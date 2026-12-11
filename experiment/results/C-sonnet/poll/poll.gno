package poll

import (
	"chain"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

var (
	deadline int64
	yes, no  int
	voted    avl.Tree // voter address string -> bool
)

func init(cur realm) {
	deadline = runtime.ChainHeight() + 100
}

// Vote records a "yes" or "no" vote, once per address, until 100 blocks after deploy.
func Vote(cur realm, option string) {
	if runtime.ChainHeight() > deadline {
		panic("voting is closed")
	}
	if option != "yes" && option != "no" {
		panic(`option must be "yes" or "no"`)
	}
	voter := cur.Previous().Address()
	key := voter.String()
	if voted.Has(key) {
		panic("already voted")
	}
	voted.Set(key, true)
	if option == "yes" {
		yes++
	} else {
		no++
	}
	chain.Emit("Voted", "option", option, "voter", key)
}

// Tally returns (yes, no).
func Tally() (int, int) { return yes, no }
