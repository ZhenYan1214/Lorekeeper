package relay

import (
	"gno.land/r/exp2/counterlib"
)

var lastBumper address

// Bump calls counterlib.Inc so that counterlib sees this realm as its direct caller.
func Bump(cur realm) int {
	lastBumper = cur.Previous().Address()
	return counterlib.Inc(cross(cur))
}

// LastBumper returns the direct caller of the last Bump.
func LastBumper() address {
	return lastBumper
}
