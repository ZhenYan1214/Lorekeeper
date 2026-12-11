package relay

import "gno.land/r/exp2/counterlib"

var lastBumper address

// Bump calls counterlib.Inc with this realm as the direct caller and returns the new count.
func Bump(cur realm) int {
	lastBumper = cur.Previous().Address()
	return counterlib.Inc(cross(cur))
}

// LastBumper returns the direct caller of the last Bump.
func LastBumper() address {
	return lastBumper
}
