package counter

import "strconv"

var (
	count int
	last  address
)

func Increment(cur realm) int {
	count++
	last = cur.Previous().Address()
	return count
}

func Count() int { return count }

func LastCaller() address { return last }

func Render(path string) string { return "Count: " + strconv.Itoa(count) }
