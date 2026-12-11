package counter

import (
	"gno.land/p/nt/ufmt/v0"
)

var (
	count      int
	lastCaller address
)

// Increment adds 1 to the counter and remembers the direct caller.
func Increment(cur realm) int {
	count++
	lastCaller = cur.Previous().Address()
	return count
}

// Count returns the current count.
func Count() int {
	return count
}

// LastCaller returns the address that last called Increment.
func LastCaller() address {
	return lastCaller
}

// Render shows the count.
func Render(path string) string {
	return ufmt.Sprintf("Count: %d", count)
}
