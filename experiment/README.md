# Does the wiki make AI write Gno that compiles?

> This is round 1. [Round 2](round2/) answers its two weak points: new tasks written after the AI page was frozen, and models that can compile and test their code.

Run on 2026-12-11 with gno v1.8.1 (the version on mainnet `gnoland-1` and testnet `onyx-1`).

## Setup

- **Task:** [spec.md](spec.md), five small realms described in plain English: a counter, a guestbook, a tip jar, a poll and a name registry. The spec names the functions but gives no Gno code, so the model has to know the current API: crossing functions, the caller, receiving and sending coins, block height, events, the `avl` package.
- **Hidden tests:** [tests/](tests/), one per task. Each folder also holds a reference answer, so `gno test ./...` at the repository root proves the tests pass on correct code.
- **Models:** Claude Sonnet and Claude Haiku, each run once per condition as an agent that could only read the spec (and, in B and C, the given documents) and write files. No compiler, no web, no other files.
- **Conditions:**
  - **A:** no documents.
  - **B:** the official gnomcp agent skill ([gnoverse/gno-mcp](https://github.com/gnoverse/gno-mcp) `skills/gno` and `skills/gno-build`, fetched 2026-12-11 at commit `69b97b6`: about 290 KB). That is after [#114](https://github.com/gnoverse/gno-mcp/commit/3e2d187) (2026-11-19), which corrected a row of the skill that had implied `avl.Tree.Get` returns two values.
  - **C:** the 22 Lorekeeper pages (the project was still called Commonplace that day) in [../seed](../seed) as they were that day (about 160 KB). The page `ai-context.md` did not exist yet; it was written afterwards, from these results.

Every file the models wrote is in [results/](results/).

## Results

| Condition | Sonnet | Haiku |
|---|---|---|
| A: no documents | 0/5 | 0/5 |
| B: official gnomcp skill | 3/5 | 2/5 |
| C: Lorekeeper | 5/5 | 5/5 |

Why they failed:

- **A, Haiku:** `import "std"` in every file (removed), and `gno.land/p/demo/avl` (not on chain).
- **A, Sonnet:** `runtime.PreviousRealm()` (does not exist) and `gno.land/p/nt/avl` without `/v0` (not on chain).
- **B, both models:** all five failures are the same line, `v, ok := tree.Get(k)`. In v1.8.1 `avl.Tree.Get` returns one value. The skill mentions it once, in a row of its security audit table; its build guidance does not. Lorekeeper lists it in [common-errors](../seed/common-errors.md), [outdated-tutorials](../seed/outdated-tutorials.md) and [interrealm-cheat-sheet](../seed/interrealm-cheat-sheet.md).

## Caveats

- Five tasks, one run per model and condition: a small sample.
- The same person wrote the tasks and most of the wiki pages, so the tasks may lean toward what the pages cover. The tasks are ordinary first realms, but judge for yourself: they are all here.
- The official skill is built for agents that also have a compiler and live chain access through gnomcp, which would let them fix errors like `Get` by trial. This test measures what the documents alone teach.

## Run it again

Requires gno v1.8.1.

```bash
bash experiment/run.sh experiment/results/C-sonnet   # grade one set of answers
```

To test another model or another set of documents, give it `spec.md` and the documents, save its files as `<folder>/<task>/<task>.gno`, and grade that folder.
