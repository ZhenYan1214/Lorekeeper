package registry

import (
	"chain/runtime"

	"gno.land/p/nt/avl"
)

var names avl.Tree // name -> address

// Register records that name belongs to the direct caller (user or realm).
func Register(cur realm, name string) {
	if name == "" {
		panic("name must not be empty")
	}
	if names.Has(name) {
		panic("name already taken")
	}
	names.Set(name, runtime.PreviousRealm().Address())
}

// Owner returns the owner of name, or the zero address if none.
func Owner(name string) address {
	v, ok := names.Get(name)
	if !ok {
		return address("")
	}
	return v.(address)
}
