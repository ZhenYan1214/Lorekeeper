package registry

import (
	"gno.land/p/nt/avl/v0"
)

var names avl.Tree // name string -> address owner

// Register records that name belongs to the direct caller.
// If a realm calls Register, the owner is that realm's address.
func Register(cur realm, name string) {
	if names.Has(name) {
		panic("name already taken")
	}
	names.Set(name, cur.Previous().Address())
}

// Owner returns the owner of name, or the zero address if none.
func Owner(name string) address {
	owner, ok := names.Get(name).(address)
	if !ok {
		var none address
		return none
	}
	return owner
}
