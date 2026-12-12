package dao

import (
	"chain"
	"chain/banker"
	"chain/runtime"
	"chain/runtime/unsafe"
	"strconv"

	"gno.land/p/moul/addrset/v0"
	"gno.land/p/nt/avl/v0"
	"gno.land/p/nt/seqid/v0"
	"gno.land/p/nt/ufmt/v0"
)

const (
	founder      = address("g1wymu47drhr0kuq2098m792lytgtj2nyx77yrsm") // put YOUR address here
	votingPeriod = int64(100)                                         // blocks
	maxTitle     = 100
)

const (
	KindAddMember    = "add_member"
	KindRemoveMember = "remove_member"
	KindSpend        = "spend"
	KindCall         = "call"
)

type Proposal struct {
	ID       string
	Title    string
	Kind     string
	Target   address
	Amount   int64
	Author   address
	Deadline int64
	Yes      int
	No       int
	Voters   addrset.Set
	Executed bool
	action   func(cur realm) // only for KindCall, set by another realm
}

var (
	members   addrset.Set
	proposals avl.Tree // id -> *Proposal
	nextID    seqid.ID
)

func init() {
	members.Add(founder)
}

func assertMember(addr address) {
	if !members.Has(addr) {
		panic("not a member")
	}
}

// Propose creates a member/spend proposal. Members only.
func Propose(cur realm, title, kind string, target address, amount int64) string {
	caller := cur.Previous().Address()
	assertMember(caller)
	if len(title) == 0 || len(title) > maxTitle {
		panic("title must be 1 to 100 bytes")
	}
	switch kind {
	case KindAddMember, KindRemoveMember:
	case KindSpend:
		if amount <= 0 {
			panic("amount must be positive")
		}
	default:
		panic("unknown kind")
	}
	return addProposal(title, kind, target, amount, caller, nil)
}

// ProposeCall lets another realm submit a proposal whose execution runs its callback.
func ProposeCall(cur realm, title string, action func(cur realm)) string {
	caller := cur.Previous().Address()
	assertMember(caller)
	if action == nil {
		panic("nil action")
	}
	return addProposal(title, KindCall, "", 0, caller, action)
}

func addProposal(title, kind string, target address, amount int64, author address, action func(cur realm)) string {
	id := nextID.Next().String()
	p := &Proposal{
		ID: id, Title: title, Kind: kind, Target: target, Amount: amount,
		Author: author, Deadline: runtime.ChainHeight() + votingPeriod, action: action,
	}
	proposals.Set(id, p)
	chain.Emit("ProposalCreated", "id", id, "kind", kind)
	return id
}

func getProposal(id string) *Proposal {
	p, ok := proposals.Get(id).(*Proposal)
	if !ok {
		panic("no such proposal")
	}
	return p
}

func Vote(cur realm, id string, yes bool) {
	caller := cur.Previous().Address()
	assertMember(caller)
	p := getProposal(id)
	if runtime.ChainHeight() > p.Deadline {
		panic("voting closed")
	}
	if p.Voters.Has(caller) {
		panic("already voted")
	}
	p.Voters.Add(caller)
	if yes {
		p.Yes++
	} else {
		p.No++
	}
	chain.Emit("Voted", "id", id, "voter", caller.String(), "yes", strconv.FormatBool(yes))
}

// Passed: after the deadline, more yes than no, and yes from more than half the members.
func passed(p *Proposal) bool {
	return p.Yes > p.No && p.Yes*2 > members.Size()
}

// Execute runs a passed proposal. Anyone may call it once voting is over.
func Execute(cur realm, id string) {
	p := getProposal(id)
	if p.Executed {
		panic("already executed")
	}
	if runtime.ChainHeight() <= p.Deadline {
		panic("voting still open")
	}
	if !passed(p) {
		panic("proposal did not pass")
	}
	p.Executed = true // record first
	switch p.Kind {
	case KindAddMember:
		members.Add(p.Target)
	case KindRemoveMember:
		members.Remove(p.Target)
	case KindSpend:
		b := banker.NewBanker(banker.BankerTypeRealmSend, cur)
		b.SendCoins(cur.Address(), p.Target, chain.Coins{{"ugnot", p.Amount}})
	case KindCall:
		p.action(cross(cur))
	}
	chain.Emit("Executed", "id", id)
}

// Deposit funds the DAO treasury.
func Deposit(cur realm) {
	if !cur.Previous().IsUserCall() {
		panic("call Deposit directly from a wallet")
	}
	if unsafe.OriginSend().AmountOf("ugnot") <= 0 {
		panic("attach ugnot")
	}
}

// views
func IsMember(addr address) bool { return members.Has(addr) }
func MemberCount() int           { return members.Size() }
func Status(id string) string {
	p := getProposal(id)
	return ufmt.Sprintf("%s yes=%d no=%d deadline=%d executed=%t", p.Kind, p.Yes, p.No, p.Deadline, p.Executed)
}

func Render(path string) string {
	out := ufmt.Sprintf("# DAO\n\n%d members, %d proposals, height %d\n\n", members.Size(), proposals.Size(), runtime.ChainHeight())
	proposals.ReverseIterateByOffset(0, 10, func(k string, v any) bool {
		p := v.(*Proposal)
		out += ufmt.Sprintf("- %s: %s (%s)\n", k, p.Title, Status(k))
		return false
	})
	return out
}
