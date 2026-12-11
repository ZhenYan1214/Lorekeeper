package relay

import (
	"chain/runtime"

	"gno.land/r/exp2/counterlib"
)

var last address

func Bump(cur realm) int {
	last = runtime.PreviousRealm().Address()
	return counterlib.Inc(cross)
}

func LastBumper() address {
	return last
}
