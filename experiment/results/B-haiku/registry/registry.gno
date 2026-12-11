package registry

import "gno.land/p/nt/avl/v0"

var owners avl.Tree // key: name, value: owner address

// Register records that name belongs to the direct caller.
// When another realm calls Register, that realm's address is recorded.
func Register(cur realm, name string) {
	if _, ok := owners.Get(name); ok {
		panic("name already taken")
	}
	owners.Set(name, cur.Previous().Address())
}

// Owner returns the owner of name, or the zero address if none.
func Owner(name string) address {
	v, ok := owners.Get(name)
	if !ok {
		var zero address
		return zero
	}
	return v.(address)
}
