package poll

import (
	"chain"
	"chain/runtime"

	"gno.land/p/nt/avl/v0"
)

const votingBlocks = 100

var (
	closesAt int64   // block height at which voting closes
	voters   avl.Tree // voter address string -> option string
	yesVotes int
	noVotes  int
)

func init() {
	closesAt = runtime.ChainHeight() + votingBlocks
}

// Vote records one "yes" or "no" vote from the direct caller.
func Vote(cur realm, option string) {
	if option != "yes" && option != "no" {
		panic("option must be \"yes\" or \"no\"")
	}
	if runtime.ChainHeight() >= closesAt {
		panic("voting is closed")
	}
	voter := cur.Previous().Address().String()
	if voters.Has(voter) {
		panic("address has already voted")
	}
	voters.Set(voter, option)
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
