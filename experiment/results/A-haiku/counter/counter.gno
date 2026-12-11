package counter

import (
	"std"
	"strconv"
)

var (
	count      int
	lastCaller std.Address
)

// Increment adds 1 to the counter and records the signer's address.
func Increment() int {
	count++
	lastCaller = std.OriginCaller()
	return count
}

// Count returns the current count.
func Count() int {
	return count
}

// LastCaller returns the address that last called Increment.
func LastCaller() std.Address {
	return lastCaller
}

// Render shows the current count.
func Render(path string) string {
	return "Count: " + strconv.Itoa(count) + "\n"
}
