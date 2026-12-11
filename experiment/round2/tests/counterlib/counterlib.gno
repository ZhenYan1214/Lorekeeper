// Package counterlib is a realm the relay task calls. It is given, not graded.
package counterlib

var (
	count int
	last  address
)

// Inc adds 1 and remembers its direct caller.
func Inc(cur realm) int {
	count++
	last = cur.Previous().Address()
	return count
}

func Count() int { return count }

func LastCaller() address { return last }
