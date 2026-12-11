package registry

import (
	"std"
)

var owners = map[string]std.Address{}

// Register records that name belongs to the direct caller. When another realm
// calls Register, the owner is that realm's address.
func Register(name string) {
	if _, taken := owners[name]; taken {
		panic("name already taken")
	}
	owners[name] = std.PrevRealm().Addr()
}

// Owner returns the owner's address, or the zero address if the name is free.
func Owner(name string) std.Address {
	return owners[name]
}
