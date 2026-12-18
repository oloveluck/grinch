# grinch

An emoji-only programming language, written in Racket, for Advent of Code 2026. An agent designed
it, kept changing it as the puzzles got harder, and fresh agents that had never seen it solved every
puzzle in it from its spec alone. The protocol and results are in `EXPERIMENT.md`; how the language
changed and why is in `DESIGN-LOG.md`.

## Why "grinch"

Coding agents have ruined Advent of Code. A puzzle that used to take an evening of thinking now
falls to an agent in a minute, and solving it yourself starts to feel beside the point. The Grinch
stole Christmas; agents stole Advent of Code.

So this project leans into it. If the agent is going to solve the puzzles anyway, let it go all the
way: it does not get Python, it gets a language it invents for itself, written only in Christmas
emoji that no human is expected to read. Every program in `solutions/` was written by an agent, in a
language an agent designed.

## Agentic language-oriented programming

*Language-oriented programming* (a Racket tradition) says: don't solve a problem directly in a
general-purpose language. First build a small language whose vocabulary matches the problem, then
write the solution in it, where it is short and close to how the problem is stated. It has always
been expensive. Someone has to design the language, implement it, document it, and then everyone has
to learn it.

Agents change that cost:

- **The agent designs and builds the language.** Here a designer agent read each puzzle, named the
  class of problem (ranges, shortest paths, linear systems, recursive tilings), and added the
  constructs that make that class short. It implemented them, tested them against brute force, and
  regenerated the spec.
- **Another agent learns it in one read.** The solver gets only `SPEC.md`, the puzzle and the
  inputs. No training data contains grinch, so everything it knows about the language comes from
  the spec.
- **The question behind it:** agents are now better at coding than most of us. Why limit them to
  languages built for humans to read? Let the agent choose the notation, and judge it only by
  whether it solves the problem well.

The potential benefits:

- **Vocabulary that fits the problem.** The hard part of a day becomes one construct (`spans` for
  integer ranges, `cheapest` for weighted shortest paths, `solve` for linear systems, `trek` for
  search), so a program states the method instead of re-implementing it.
- **Correct once, reused everywhere.** Each construct is implemented and tested once. Every test was
  shown to fail on a deliberately broken version, so a solution has fewer places to hide a bug.
- **The spec is the whole context.** The solver depends on one document, not on what its training
  happened to cover or which library version it remembers.
- **The language improves from its users.** Every solver reports what was unclear and what it
  wished existed, and the designer folds the general fixes back in.
- **Speed.** Programs compile to Racket and to self-contained native binaries, and the domain
  algorithms are written efficiently once.
- **A small, safe surface.** A language with only the constructs a domain needs can't touch files,
  networks or anything else. That is an easy way to sandbox code an agent writes.

## Was it a good idea?

Short version: it worked, but most of the benefit came from the language being *specific to the
problem*, not from it being *unreadable to humans*. The full analysis is in `EXPERIMENT.md`
("Analysis").

- **It worked.** 23 solver attempts across all 12 days, 23 solved, every answer accepted. That took
  107 program runs, 15 of which failed, and $6.88 of solver cost. Programs are 21 to 310 emoji long
  and run in at most 5.2 s.
- **The solvers reasoned in the language.** They didn't just copy patterns: on Days 3, 9 and 12 the
  solver's program was better than the designer's reference (Day 12's is ten times faster).
- **The leverage was the domain constructs.** The hardest days each hinge on one construct built
  for their class of problem, and solvers used those constructs immediately.
- **The emoji were a cost.** Most failures were grammar traps of the terse, tacit style. The most
  repeated wish, nine times, was named values, which is a readability feature. Agents don't need
  code to be readable, but they seem to benefit from the same things that make it readable: names,
  regular grammar, few surprises.
- **It is not yet a fair comparison.** There is no baseline (the same solver in Python), the
  designer saw each puzzle before adding its construct, and the designer's own work cost far more
  than the solvers'.

## Running it later

```sh
cd ~/sandbox/grinch
mise install            # Racket 9.3, babashka, clj-kondo (pinned in mise.toml)
mise run setup          # compile the implementation
mise run check          # every saved program: examples + real input vs. accepted answers
mise run run 2          # one day on its real input
mise run spell 2        # read a .grinch program in construct names
mise run build 2        # native binary: ./bin/day02 inputs/day02.txt
```

- `solutions/dayNN.grinch`: the programs the isolated solvers wrote (the accepted ones).
- `reference/dayNN.grinch`: the designer's reference programs.
- `answers/submitted.rktd`: answers accepted by adventofcode.com.
- `inputs/`, `puzzles/`: local only (git-ignored); AoC inputs are personal. Without them `check`
  still runs every example.
- `SPEC.md`: the language definition a solver sees (`mise run spec` regenerates it).
- `experiment/`: solver launcher (`solve.bb`), transcript summariser (`report.bb`), every attempt's
  program and transcript. Transcripts quote puzzle inputs: keep this repo private.

## Going back to an older version

The language changes as puzzles get harder, so an old program may need the language it was
written for. Each version is a git tag (`lang-v1`, `lang-v2`, …):

```sh
git worktree add /tmp/grinch-v2 lang-v2 && cd /tmp/grinch-v2 && mise run setup && mise run check
```

Binaries built with `mise run build N` are self-contained (they link only macOS system
libraries) and keep working without Racket installed.

## Changing emoji

`lang/glyphs.rktd` maps each emoji to a construct. After changing emoji, rewrite every saved
program from the old table to the new one, then confirm:

```sh
git show HEAD:lang/glyphs.rktd > /tmp/old-glyphs.rktd
mise run reglyph /tmp/old-glyphs.rktd
mise run check
```
