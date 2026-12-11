package relay

import (
	"gno.land/r/exp2/counterlib"
)

// lastBumper is the direct caller of the last Bump.
var lastBumper address

// Bump calls counterlib.Inc with this realm as the direct caller and returns the new count.
func Bump(cur realm) int {
	count := counterlib.Inc(cross(cur))
	lastBumper = cur.Previous().Address()
	return count
}

// LastBumper returns the address of the direct caller of the last Bump.
func LastBumper() address {
	return lastBumper
}
