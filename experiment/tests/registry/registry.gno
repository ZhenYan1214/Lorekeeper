package registry

import "gno.land/p/nt/avl/v0"

var owners avl.Tree

func Register(cur realm, name string) {
	if owners.Has(name) {
		panic("name taken")
	}
	owners.Set(name, cur.Previous().Address())
}

func Owner(name string) address {
	v, _ := owners.Get(name).(address)
	return v
}
