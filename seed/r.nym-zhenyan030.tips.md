# Gno tip of the block

**Package:** `gno.land/r/nym-zhenyan030/tips`

## What it does

Shows one Gno tip per block. The realm stores no tip text: each tip is a section of a page on this wiki, read with `lorekeeper.Section` every time the realm renders. Fix a section here and the tip changes there in the same block, with nothing redeployed.

## How to use it

- `/r/nym-zhenyan030/tips` shows the tip for the current block, `:all` lists them, `:<n>` shows one.
- `:about` shows this page, read live with `lorekeeper.Doc("gno.land/r/nym-zhenyan030/tips")`.
- If readers flag a tip's page as outdated, the tip shows a warning that links to their reasons.

## Gotchas

- Renaming a heading on a wiki page breaks the tip that points at it; the tip then shows a link to the page instead.
- The tip list itself is in the realm's code, so adding a tip means deploying a new version.

## Changelog

- First version with `:about` and review warnings, built on [[gno.land/r/nym-zhenyan030/lorekeeper]].
