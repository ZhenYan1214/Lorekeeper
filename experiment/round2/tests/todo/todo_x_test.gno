package todo_test

import (
	"strings"
	"testing"

	"gno.land/p/nt/testutils/v0"
	"gno.land/p/nt/uassert/v0"
	"gno.land/r/exp2/todo"
)

func TestTodo(cur realm, t *testing.T) {
	alice := testutils.TestAddress("alice")
	bob := testutils.TestAddress("bob")

	testing.SetRealm(testing.NewUserRealm(alice))
	uassert.Equal(t, 1, todo.Add(cross(cur), "milk"))
	uassert.Equal(t, 2, todo.Add(cross(cur), "eggs"))
	uassert.AbortsContains(t, cur, "", func() { todo.Add(cross(cur), "") })

	testing.SetRealm(testing.NewUserRealm(bob))
	uassert.Equal(t, 3, todo.Add(cross(cur), "bread"))
	uassert.AbortsContains(t, cur, "", func() { todo.Complete(cross(cur), 1) })
	uassert.AbortsContains(t, cur, "", func() { todo.Complete(cross(cur), 99) })

	testing.SetRealm(testing.NewUserRealm(alice))
	todo.Complete(cross(cur), 1)

	out := todo.Render(alice.String())
	m, e := strings.Index(out, "- [x] milk"), strings.Index(out, "- [ ] eggs")
	uassert.True(t, m >= 0 && e > m, "alice's list in order: "+out)
	uassert.False(t, strings.Contains(out, "bread"), "only alice's todos")
	uassert.True(t, strings.Contains(todo.Render(""), "3 todos"), "home shows the count")
}
