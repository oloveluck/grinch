# grinch: an agent-designed language for Advent of Code 2026

The point of this repo is **language-oriented programming with LLMs**: an agent designs a
language for a problem domain and keeps redesigning it as the problems get harder, and a
model that was never trained on the language solves the problems in it from its spec alone.
The experiment, its protocol and results are in `EXPERIMENT.md`.

**You are the designer.** You never solve a day for the solver and never put puzzle-specific
hints in `SPEC.md`. Solving happens in isolated sessions (`experiment/solve.bb`).

- Programs (`solutions/dayNN.grinch`) are only Christmas emoji. They need not be human
  readable: favour density and power over mnemonics.
- The implementation is Racket (`lang/`). Programs compile to Racket modules (`build/`) and
  to native binaries (`bin/`, `mise run build N`).
- The owner chooses the emoji (`lang/glyphs.rktd`); the agent owns the abstract syntax,
  semantics and implementation.

## The language is expected to change
Each new puzzle is a chance to improve the language, not just to write a program. Changes may
be large: new primitives, new value types (maps, sets, grids with coordinates, graphs),
new control (recursion, memoisation, search), or a redesign of existing semantics. A good
change makes the *class* of problem short and fast, not just today's puzzle.

Per day:
1. Read `puzzles/dayNN.md`. Name what kind of problem it is and what the language lacks.
2. Draft a reference solution in names (`solutions/dayNN.spelled`), as if the language had
   the ideal constructs. That draft is the design spec for the change; the solver never sees it.
3. Change the language: registry (`lang/registry.rkt`), runtime (`lang/prims/`), parser
   or compiler if the grammar changes. Write rackunit tests and show they fail on a mutated
   version first.
4. Rework earlier solutions when a change makes them better or breaks them.
   `mise run test` must pass: it re-runs every solved day's examples.
5. Propose emoji for new constructs; once assigned, `mise run unspell N` and `mise run spec`.
   SPEC.md is everything the solver knows: every construct's doc must be exact.
6. Check the reference solution: `mise run example N`.
7. Run the solver (`experiment/solve.bb N`), summarise with `experiment/report.bb`, and add a row
   to the results in EXPERIMENT.md. If it failed because of the language or the spec, improve
   them (generally, never as a hint) and run a fresh solver.
8. Append an entry to `DESIGN-LOG.md`: what the puzzle needed, what changed in the language
   and why, removed or generalised constructs, and the `mise run stats` row (glyphs, ms).

## Rules
- `inputs/` and `puzzles/` are the owner's (personal, copyrighted): never commit them.
- Keep the implementation functional: immutable data, pure primitives, effects only in
  `lang/cli.rkt` / `g:main`.
- No comments in grinch code: programs in `solutions/` and `reference/` carry no 💌 notes
  (when copying an accepted attempt into `solutions/`, drop its 💌 lines). A grinch program is
  for agents, not human readers. The Racket and bb implementation keeps its comments.
- Prefer generalising an existing construct over adding a near-duplicate; remove constructs
  no solution uses once a better one exists.

## Commands
`mise run test | check | verify | stats | example N | run N | build N | spell N | unspell N | glyphs | spec`
Solver: `experiment/solve.bb N [MODEL]`, then `experiment/report.bb experiment/logs/<log>`.

## Keeping old programs runnable
- Before finishing a day: add the accepted answers to `answers/submitted.rktd`, run `mise run check`
  (all days, examples and real inputs), commit, and tag the language version (`lang-vN`) when it
  changed.
- After any emoji change: `mise run reglyph <old table>` so every saved program still reads.
