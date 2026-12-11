package counter

import "strconv"

var (
	count int
	last  address
)

// Increment adds 1 to the counter and remembers the direct caller.
func Increment(cur realm) int {
	count++
	last = cur.Previous().Address()
	return count
}

// Count returns the current count.
func Count() int { return count }

// LastCaller returns the address that last called Increment.
func LastCaller() address { return last }

func Render(path string) string {
	return "Count: " + strconv.Itoa(count)
}
