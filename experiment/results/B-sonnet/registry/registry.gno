package registry

import "gno.land/p/nt/avl/v0"

var names avl.Tree // name -> address

// Register records that name belongs to the direct caller (a user or a calling realm).
func Register(cur realm, name string) {
	if name == "" {
		panic("empty name")
	}
	if names.Has(name) {
		panic("name already taken")
	}
	names.Set(name, cur.Previous().Address())
}

// Owner returns the owner of name, or the zero address if unregistered.
func Owner(name string) address {
	if v, ok := names.Get(name); ok {
		return v.(address)
	}
	return address("")
}
