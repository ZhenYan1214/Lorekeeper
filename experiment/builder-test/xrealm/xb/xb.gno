package xb

import "gno.land/r/buildertest/xa"

func CallA(cur realm) string {
	return xa.Ping(cross(cur), "hi from b")
}

func CallTrusted(cur realm) {
	xa.TrustedOnly(cross(cur))
}

func MyAddrAsSeenByA(cur realm) address {
	return xa.WhoAmIToYou(cross(cur))
}

func IncViaNoCur(cur realm) int { return xa.IncNoCur() }

func WriteSharedTree(cur realm) { xa.SharedTree().Set("evil", 1) }
