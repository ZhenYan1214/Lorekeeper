# Is the `tree.Get` mistake the official skill's, or ours?

A check run on 2026-12-12, before reporting the gap to gno-mcp. Filed as [gnoverse/gno-mcp#126](https://github.com/gnoverse/gno-mcp/issues/126), with the fix as [gnoverse/gno-mcp#127](https://github.com/gnoverse/gno-mcp/pull/127): the same two facts in three lines, pointing at `tree.gno` as gno-mcp's skill guide asks.

## The question

In both rounds of the AI test, models that read the official gnomcp skill wrote `v, ok := tree.Get(k)`. That does not compile on gno v1.8.1, because `avl.Tree.Get` returns one value. Was that a gap in the skill, or the way the test used it?

## What the skill says

The latest skill, at `710754e` (2026-12-08, unchanged since round 2), states the arity once: in a YELLOW row of the audit table in `references/security.md`, fixed by gno-mcp#114. The references an agent loads to write a realm show no lookup:

- `patterns.md` shows `Set` and `Iterate`.
- `stdlib.md` lists only the avl package path.
- `memory.md` sends readers to `stdlib.md` for "the `gno.land/p/nt/avl/v0` … API", which is not there.

## Setup

- The tasks were bank, todo and faucet from [round 2](../round2/spec.md) ([task.md](task.md)), graded by round 2's hidden tests.
- There were two conditions, and the only difference between them is [skill-fix.patch](skill-fix.patch):
  - **base:** the skill `skills/` at `710754e`, unchanged.
  - **fixed:** the same skill plus the patch: one `Get` line in the `patterns.md` example, and a short table of avl methods in `stdlib.md`.
- Each condition ran with Claude Sonnet and Claude Haiku, two runs each. That makes 8 agents and 24 realms.
- Each agent was told to start at `gno/SKILL.md` and follow its routing, as an installed skill is used. The skill says it works without an MCP server. Agents read only the skill folder and the task, ran no compiler and wrote files only.
- Grading: `bash grade.sh answers/<run>` type-checks each realm with `gno lint`, then runs the hidden tests.

## Results

| Condition | Run | Passed | Tasks with `v, ok := tree.Get` |
|---|---|---|---|
| base | Sonnet 1 | 1/3 | 2 |
| base | Sonnet 2 | 1/3 | 2 |
| base | Haiku 1 | 0/3 | 3 |
| base | Haiku 2 | 3/3 | 0 |
| **base total** | | **5/12** | **7/12** |
| fixed | Sonnet 1 | 3/3 | 0 |
| fixed | Sonnet 2 | 3/3 | 0 |
| fixed | Haiku 1 | 3/3 | 0 |
| fixed | Haiku 2 | 3/3 | 0 |
| **fixed total** | | **12/12** | **0/12** |

Every base failure was `assignment mismatch: 2 variables but X.Get returns 1 value`, and nothing else. `security.md`, the one file that states the arity, was in the folder for every agent.

## Caveats

- This is a small sample: two runs per model and condition.
- I wrote the patch, and I wrote the tasks in round 2.
- An agent with a compiler fixes this error in one or two extra compiles (see [round 2](../round2/)). The cost is those extra tries, or a failed deploy. On Onyx, 4 packages from 3 deployers never went live because of this line ([field report](../../seed/onyx-field-report.md)).
