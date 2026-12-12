# Round 2: new tasks, and a compiler

Run on 2026-12-11 with gno v1.8.1. [Round 1](../README.md) had two weaknesses:

- The page that won, `ai-context.md`, was written after round 1, from its failures.
- The models had no compiler. Real agents do, so they can fix an error by trying again.

Round 2 fixes both. The tasks are new and the page is frozen, and in the second run each model could compile and test its code as often as it liked, up to 8 times per task.

## Setup

- **Tasks:** [spec.md](spec.md) describes five new realms in plain English: a bank, a to-do list, an auction, a faucet and a relay. The relay calls another realm, `counterlib`, which is given. Together they need deposits and withdrawals, events, block heights, per-address storage, `Render`, and calling another realm as yourself.
- **Hidden tests:** [tests/](tests/) has one folder per task with a reference answer and hidden tests. `gno test ./experiment/round2/...` at the repository root shows the tests pass on correct code. [run.sh](run.sh) grades a folder of answers. [check.sh](check.sh) is the check tool the agents were given.
- **Models:** Claude Sonnet and Claude Haiku, each run once per condition as an agent. It could read the spec and that condition's documents and write files, and do nothing else: no web, no other files, no gno source.
- **Conditions:**
  - **A:** no documents.
  - **B:** the official gnomcp agent skill: `skills/` from [gnoverse/gno-mcp](https://github.com/gnoverse/gno-mcp) at commit `710754e` (2026-12-08), 16 files, 268 KB.
  - **C:** only ai-context.md, 6 KB, unchanged since before these tasks were written. The exact text the models read is frozen in [ai-context-as-tested.md](ai-context-as-tested.md); the live page has changed since.
- **Two runs:**
  - **Run 1** gave the agents a check command that was meant to compile. It ran `gno test`, which compiles nothing in a folder without test files, and no agent wrote tests. Every check said OK, so in effect run 1 had no compiler, and the agents believed their code worked. The bug was mine, but it is also the realistic case of an agent that trusts a green check.
  - **Run 2** fixed the check to run `gno lint` (the type checker) and then `gno test`. Outputs and logs were reset and each agent started over.

Every file the models wrote and every check they ran is in [results/](results/): `no-compiler/` for run 1, `with-compiler/` for run 2, with one log line per check.

## Results

Hidden tests passed, out of 5:

| Condition | Run 1, no compiler | Run 2, with compiler | Checks used in run 2 |
|---|---|---|---|
| A, Sonnet: no documents | 0/5 | 3/5 | 20 |
| A, Haiku: no documents | 0/5 | 0/5 | 5 (gave up) |
| B, Sonnet: official skill | 3/5 | 5/5 | 11 |
| B, Haiku: official skill | 5/5 | 5/5 | 6 |
| C, Sonnet: ai-context.md | 5/5 | 5/5 | 5 |
| C, Haiku: ai-context.md | 5/5 | 5/5 | 5 |

Tasks right on the first check in run 2: A 3/10, B 7/10, **C 10/10**.

Agent tokens and time in run 2:

| | Sonnet | Haiku |
|---|---|---|
| A | 72.5k, 103 s | 70.1k, 50 s |
| B | 94.0k, 50 s | 107.7k, 67 s |
| C | 65.4k, 27 s | 73.1k, 50 s |

## What went wrong

- **A, Sonnet, run 2:** it guessed `runtime.PreviousRealm`, `banker.OriginSend` and about 25 other names, all of which don't exist. It got `bank` to compile on its 8th check with a workaround: it inferred the deposit from the realm's balance, using `banker.NewBanker(banker.BankerTypeReadonly, cur)`. That compiles and panics at run time with `use NewReadonlyBanker for BankerTypeReadonly`, and `auction` failed the same way.
- **A, Haiku, run 2:** it imported `std` in every file. The error it got, `open /home/.../gnovm/stdlibs/std: no such file or directory`, reads like a broken install. The agent concluded the environment was broken and stopped after one check per task. A compiler does not help an agent that cannot read the error. [common-errors](../../seed/common-errors.md) lists this exact message and its fix.
- **B:** every failure and every failed check was `v, ok := tree.Get(k)`, the same line as in round 1: Sonnet in two tasks in run 1, and Sonnet in three tasks and Haiku in one in run 2. In v1.8.1 `avl.Tree.Get` returns one value. With a compiler, they fixed it in one or two extra checks per task (Sonnet's log shows three checks on those tasks; by its own account one of each was a rerun of unchanged code after a failed edit). The official skill's build guidance still shows no `Get` lookup, so I checked it in a controlled test ([../get-fix](../get-fix/)) and filed it as [gnoverse/gno-mcp#126](https://github.com/gnoverse/gno-mcp/issues/126).
- **C:** no failures in either run, and every task compiled on its first check.

## What this shows, and what it doesn't

- **A compiler closes most of the gap for a strong model.** With a compiler, the official skill reached 5/5 too. ai-context.md's advantage moves from "works vs doesn't" to cost. It needed 5 checks instead of 6 or 11, and Sonnet used the fewest tokens and least time of all six agents. On a real chain, each failed check would be a failed deploy or a confused user.
- **Without a working compiler, the gap stays.** In run 1 every agent believed its code worked, and only C was right every time.
- **No documents fails even with a compiler.** Sonnet reached 3/5 in 20 checks. Haiku misread the first error and gave up.

## Caveats

- One run per model and condition, five tasks: a small sample. A difference of one task is noise.
- I wrote ai-context.md and these tasks, and the tasks were written after ai-context.md existed. The tasks are ordinary first realms and are all here; judge for yourself whether they lean toward the page.
- The agents were told which files they may read; nothing enforced it. I checked all 12 transcripts afterwards (187 tool calls, not counting each final report): every call touched only the spec, that condition's documents, the agent's own output folder or the check command.
- B's skill is meant to be used with gnomcp's live chain tools, which this test did not give it.

## Run it again

Requires gno v1.8.1 and WSL or Linux.

```bash
gno test ./experiment/round2/...               # the reference answers pass the hidden tests
bash experiment/round2/run.sh experiment/round2/results/with-compiler/C-haiku   # grade one set of answers
```
