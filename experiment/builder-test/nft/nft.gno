package nft

import (
	"chain"
	"chain/banker"
	"chain/runtime/unsafe"
	"strconv"

	"gno.land/p/nt/grc721/v0"
	"gno.land/p/nt/ownable/v0"
	"gno.land/p/nt/ufmt/v0"
)

const (
	ownerAddr = address("g1wymu47drhr0kuq2098m792lytgtj2nyx77yrsm") // put YOUR address here
	mintFee   = int64(1_000_000)                                    // 1 GNOT
	maxSupply = 1000
)

var (
	collection *grc721.Token
	ledger     *grc721.PrivateLedger // mint rights: never export
	teller     grc721.Teller
	owner      = ownable.NewWithAddress(ownerAddr)
	minted     int
)

func init(cur realm) {
	collection, ledger = grc721.NewToken("Gnome Cards", "GCARD", 0, cur)
	teller = ledger.CallerTeller()
}

// Mint mints the next token to the caller for exactly mintFee ugnot.
func Mint(cur realm) string {
	if !cur.Previous().IsUserCall() {
		panic("call Mint directly from a wallet")
	}
	if unsafe.OriginSend().AmountOf("ugnot") != mintFee {
		panic("send exactly 1000000ugnot")
	}
	if minted >= maxSupply {
		panic("sold out")
	}
	minted++
	tid := grc721.TokenID(strconv.Itoa(minted))
	to := cur.Previous().Address()
	if err := ledger.Mint(to, tid); err != nil {
		panic(err.Error())
	}
	chain.Emit("Minted", "to", to.String(), "tid", string(tid))
	return string(tid)
}

func Transfer(cur realm, to address, tid string) {
	from := cur.Previous().Address()
	if err := teller.TransferFrom(0, cur, from, to, grc721.TokenID(tid)); err != nil {
		panic(err.Error())
	}
}

func Approve(cur realm, to address, tid string) {
	if err := teller.Approve(0, cur, to, grc721.TokenID(tid)); err != nil {
		panic(err.Error())
	}
}

func TransferFrom(cur realm, from, to address, tid string) {
	if err := teller.TransferFrom(0, cur, from, to, grc721.TokenID(tid)); err != nil {
		panic(err.Error())
	}
}

// Withdraw sends all collected fees to the owner.
func Withdraw(cur realm) int64 {
	owner.AssertOwnedBy(cur.Previous().Address())
	b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
	bal := b.GetCoin(cur.Address(), "ugnot")
	if bal == 0 {
		panic("nothing to withdraw")
	}
	b.SendCoins(cur.Address(), ownerAddr, chain.NewCoins(chain.NewCoin("ugnot", bal)))
	return bal
}

func OwnerOf(tid string) address {
	a, err := collection.OwnerOf(grc721.TokenID(tid))
	if err != nil {
		panic(err.Error())
	}
	return a
}

func BalanceOf(addr address) int64 {
	n, err := collection.BalanceOf(addr)
	if err != nil {
		panic(err.Error())
	}
	return n
}

func Render(path string) string {
	return ufmt.Sprintf("# Gnome Cards\n\n%d of %d minted. Fee: %d ugnot.", minted, maxSupply, mintFee)
}
