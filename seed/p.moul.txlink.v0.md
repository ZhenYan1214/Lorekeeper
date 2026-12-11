# txlink

**Package:** `gno.land/p/moul/txlink/v0`

## What it does

Builds links to gnoweb's `$help` page for one of your realm's functions, with arguments filled in. The reader clicks, checks the form and signs with their wallet. It is how a `Render` page offers buttons like "Vote" or "Tip".

## How to use it

```go
import "gno.land/p/moul/txlink/v0"

func Render(path string) string {
	return "[Vote yes](" + txlink.Call("Vote", "option", "yes") + ")"
}
```

Inside the realm `gno.land/r/alice/app`:

| Call | Link |
|---|---|
| `txlink.Call("Add")` | `/r/alice/app$help&func=Add` |
| `txlink.Call("Add", "text", "hello world", "n", "2")` | `/r/alice/app$help&func=Add&n=2&text=hello+world` |
| `txlink.NewLink("Tip").AddArgs("to", "bob").SetSend("1000ugnot").URL()` | `/r/alice/app$help&func=Tip&.send=1000ugnot&to=bob` |
| `txlink.Realm("gno.land/r/bob/poll").Call("Vote", "id", "7")` | `/r/bob/poll$help&func=Vote&id=7` |

## Gotchas

- Arguments are key-value pairs: an odd number panics. The keys are the function's parameter names.
- Arguments come out sorted by key and URL-encoded (a space becomes `+`).
- `Call` uses the realm the code runs in. In an external test (`package app_test`), that is the test package: the link comes out as `/r/alice/app_test$help&…`. Use `txlink.Realm("gno.land/r/alice/app")` for a fixed path.
- Keys starting with `.` are reserved (`.send`): `AddArgs(".send", …)` panics. Use `SetSend`.
- A link fills in a form; it does not sign anything. Never render links built from text other people wrote without escaping it: a page could dress a call to your admin function up as something harmless.

Checked with `gno test` on v1.8.1. Source: [txlink.gno](https://github.com/gnolang/gno/blob/v1.8.1/examples/gno.land/p/moul/txlink/v0/txlink.gno).
