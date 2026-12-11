package registry

import "gno.land/p/nt/avl/v0"

var names avl.Tree // name -> address

// Register claims name for the direct caller (a user, or the realm that called us).
func Register(cur realm, name string) {
	if name == "" {
		panic("empty name")
	}
	if names.Has(name) {
		panic("name already taken")
	}
	names.Set(name, cur.Previous().Address())
}

// Owner returns the owner of name, or the zero address if none.
func Owner(name string) address {
	v, _ := names.Get(name).(address)
	return v
}
