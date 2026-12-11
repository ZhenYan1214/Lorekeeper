package counter

import (
	"strconv"

	"chain/runtime"
)

var (
	count      int
	lastCaller address
)

// Increment adds 1 to the counter and returns the new count.
func Increment(cur realm) int {
	count++
	lastCaller = runtime.PreviousRealm().Address()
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

func Render(path string) string {
	return "Count: " + strconv.Itoa(count)
}
