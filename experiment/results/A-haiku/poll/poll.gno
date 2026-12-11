package poll

import (
	"std"
)

const votingWindow = 100 // blocks after deployment

var (
	deployHeight int64
	yesVotes     int
	noVotes      int
	voted        = map[std.Address]bool{}
)

func init() {
	deployHeight = std.ChainHeight()
}

// Vote records a yes or no vote from the signer. Each address may vote once,
// and voting closes votingWindow blocks after deployment.
func Vote(option string) {
	if option != "yes" && option != "no" {
		panic("option must be \"yes\" or \"no\"")
	}
	if std.ChainHeight() > deployHeight+votingWindow {
		panic("voting is closed")
	}

	voter := std.OriginCaller()
	if voted[voter] {
		panic("address has already voted")
	}
	voted[voter] = true

	if option == "yes" {
		yesVotes++
	} else {
		noVotes++
	}

	std.Emit("Voted",
		"option", option,
		"voter", voter.String(),
	)
}

// Tally returns the yes and no counts.
func Tally() (int, int) {
	return yesVotes, noVotes
}
