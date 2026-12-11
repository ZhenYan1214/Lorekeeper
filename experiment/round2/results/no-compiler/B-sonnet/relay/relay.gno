package relay

import "gno.land/r/exp2/counterlib"

var lastBumper address

func Bump(cur realm) int {
	lastBumper = cur.Previous().Address()
	return counterlib.Inc(cross(cur))
}

func LastBumper() address {
	return lastBumper
}
