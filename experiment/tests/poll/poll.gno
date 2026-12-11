package poll

import (
	"chain"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

var (
	start   = runtime.ChainHeight()
	voted   avl.Tree
	yes, no int
)

func Vote(cur realm, option string) {
	if runtime.ChainHeight() > start+100 {
		panic("voting is closed")
	}
	voter := cur.Previous().Address()
	if voted.Has(voter.String()) {
		panic("already voted")
	}
	switch option {
	case "yes":
		yes++
	case "no":
		no++
	default:
		panic("option must be yes or no")
	}
	voted.Set(voter.String(), option)
	chain.Emit("Voted", "option", option, "voter", voter.String())
}

func Tally() (int, int) { return yes, no }
