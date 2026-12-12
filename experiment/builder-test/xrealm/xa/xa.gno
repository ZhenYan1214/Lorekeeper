package xa

import (
	"chain"

	"gno.land/p/nt/avl/v0"
)

const trusted = "gno.land/r/buildertest/xb"

var calls avl.Tree // caller pkgpath (or user address) -> int

// Ping is a crossing function other realms call. It records who called,
// and rejects users: only code may call it.
func Ping(cur realm, msg string) string {
	prev := cur.Previous()
	if prev.IsUser() {
		panic("only realms may call Ping")
	}
	path := prev.PkgPath()
	n, _ := calls.Get(path).(int)
	calls.Set(path, n+1)
	chain.Emit("Pinged", "by", path, "msg", msg)
	return "pong to " + path
}

// TrustedOnly accepts calls from one realm only.
func TrustedOnly(cur realm) {
	if cur.Previous().PkgPath() != trusted {
		panic("caller is not " + trusted)
	}
	n, _ := calls.Get("trusted").(int)
	calls.Set("trusted", n+1)
}

func CallsFrom(path string) int {
	n, _ := calls.Get(path).(int)
	return n
}

// CallerAddr returns the address A sees for the realm that called it.
func WhoAmIToYou(cur realm) address { return cur.Previous().Address() }

var counter int

var shared = avl.NewTree()

// IncNoCur is an exported non-crossing function that writes state.
func IncNoCur() int {
	counter++
	return counter
}

func Counter() int { return counter }

// SharedTree returns the stored pointer (realm-security item 8 says not to).
func SharedTree() *avl.Tree { return shared }

func SharedSize() int { return shared.Size() }
