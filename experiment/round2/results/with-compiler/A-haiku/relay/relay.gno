package relay

import (
	"std"

	"gno.land/r/exp2/counterlib"
)

var lastBumper std.Address

// Bump calls counterlib.Inc so that counterlib sees this realm as its direct caller.
func Bump(cur realm) int {
	lastBumper = std.PrevRealm().Addr()
	return counterlib.Inc(cur)
}

// LastBumper returns the direct caller of the last Bump.
func LastBumper() std.Address {
	return lastBumper
}
