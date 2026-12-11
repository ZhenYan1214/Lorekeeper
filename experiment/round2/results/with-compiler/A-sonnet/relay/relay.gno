package relay

import (

	"gno.land/r/exp2/counterlib"
)

var last address

func Bump(cur realm) int {
	last = cur.Previous().Address()
	return counterlib.Inc(cross(cur))
}

func LastBumper() address {
	return last
}
