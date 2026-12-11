package counter

import "strconv"

var (
	count      int
	lastCaller address
)

// Increment adds 1 to the counter and returns the new count.
// It records the address of the direct caller.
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

// Render shows the current count.
func Render(path string) string {
	return "Count: " + strconv.Itoa(count)
}
