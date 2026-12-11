package poll

import (
	"chain"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

// votingBlocks is how many blocks after deployment voting stays open.
const votingBlocks = 100

var (
	startHeight int64
	yesVotes    int
	noVotes     int
	voted       avl.Tree // key: voter address string
)

func init() {
	startHeight = int64(runtime.ChainHeight())
}

// Vote records a single "yes" or "no" vote from the direct caller.
func Vote(cur realm, option string) {
	if option != "yes" && option != "no" {
		panic("option must be \"yes\" or \"no\"")
	}
	if int64(runtime.ChainHeight()) >= startHeight+votingBlocks {
		panic("voting is closed")
	}
	voter := cur.Previous().Address().String()
	if _, ok := voted.Get(voter); ok {
		panic("address has already voted")
	}
	voted.Set(voter, option)
	if option == "yes" {
		yesVotes++
	} else {
		noVotes++
	}
	chain.Emit("Voted", "option", option, "voter", voter)
}

// Tally returns the yes and no counts.
func Tally() (int, int) {
	return yesVotes, noVotes
}
