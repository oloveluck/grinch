# grinch 🎄

<p align="center">
  <img src="docs/grinch.svg" alt="A sly green robot in a Santa hat tiptoes away from a Christmas tree, carrying its gold star and shushing the viewer" width="640">
</p>

An emoji-only programming language for Advent of Code 2026. An agent designed
it, kept rebuilding it as the puzzles got meaner, and fresh agents that had never seen it solved
every single puzzle in it from a spec. No human wrote a line of the solutions, and no human is
really expected to read them.

The lab notebook is `EXPERIMENT.md`. The language's diary (23 versions of it growing up) is
`DESIGN-LOG.md`.

## Why "grinch"

Coding agents have ruined Advent of Code. A puzzle that used to cost you an evening, a pot of
coffee and one small existential crisis now falls to an agent in about a minute. Solving it
yourself starts to feel like hand-washing dishes next to a dishwasher that also writes poetry. The
Grinch stole Christmas; the agents stole Advent of Code.

So this project stops resisting and leans all the way in. If the agent is going to solve the
puzzles anyway, it doesn't get Python. It gets a language it invents for itself, written entirely in
Christmas emoji, with no concessions to the humans watching. The little green robot up there is
the culprit, and it isn't sorry.

## A taste

Day 1 asks for the product of the three most common numbers in a list. Here is the program the
solver wrote:

```
🎆 🐔🥛 🧸🪅 🌛💚🕯️🌜🥨⭐ 🍬
```

Read right to left, that is (`mise run spell 1` translates it):

```
product 3 take sort spread ( sub count ) also unique ints
```

Every integer in the input (🍬), each distinct value paired with its count (⭐ 🥨 🕯️), sorted by
the negated counts (💚 🪅 🧸), the first three taken (🐔🥛), multiplied together (🎆). It ran first
time. Day 12's program is 310 emoji long and walks a map 19¹⁰ cells across in under a third of a
second.

## It compiles to native binaries

A grinch program isn't interpreted. The compiler turns it into a Racket module, and
`raco exe` turns that into a native executable. The executable stands alone: it needs no Racket,
no grinch and no repo, so you can hand `bin/day01` to a friend and let them wonder what on earth
it is.

```sh
mise run build 1                     # compiles solutions/day01.grinch to bin/day01
./bin/day01 inputs/day01.txt         # reads the input file…
./bin/day01 < inputs/day01.txt       # …or standard input
```

The binary prints `part 1: …` and `part 2: …`. `mise run verify` builds the binary for every
day and checks each one against the answers adventofcode.com accepted. Today all 12 pass.

## Agentic language-oriented programming

*Language-oriented programming* is an old Racket idea: don't solve a problem directly in a
general-purpose language. First build a small language whose vocabulary matches the problem, then
write the solution in that, where it comes out short and close to how the problem is stated. The
catch has always been the cost. Somebody has to design the language, implement it, document it,
and then everybody has to learn it. Usually that somebody gives up and writes a function instead.

Agents change the economics:

- **The agent designs and builds the language.** A designer agent read each puzzle, named its
  class of problem (ranges, shortest paths, linear systems, recursive tilings), and added the
  constructs that make that class short. It implemented them, tested them against brute force, and
  regenerated the spec.
- **Another agent learns it in one read.** The solver gets `SPEC.md`, the puzzle and the inputs,
  and nothing else. No training data anywhere contains grinch, so everything it knows about the
  language comes from those pages.
- **The question behind it:** agents are now far better at coding than most of us. Why make them
  write in languages built for human eyes? Let the agent pick the notation, and judge the result
  only by whether it solves the problem well.

What that could buy you:

- **Vocabulary that fits the problem.** The hard part of a day becomes one construct (`spans` for
  integer ranges, `cheapest` for weighted shortest paths, `solve` for linear systems, `trek` for
  search), so a program states the method instead of re-implementing it at 2 a.m.
- **Correct once, reused everywhere.** Each construct is implemented and tested once, and every
  test was shown to fail on a deliberately broken version. A solution has fewer places to hide a
  bug.
- **The spec is the whole context.** The solver depends on one document, not on whatever its
  training happened to cover or which library version it half-remembers.
- **The language improves from its users.** Every solver files a little complaint letter (what
  was unclear, what it wished existed), and the designer folds the general fixes back in.
- **Speed.** Programs compile to Racket and to self-contained native binaries, and the clever
  algorithms are written efficiently once.
- **A small, safe surface.** A language with only the constructs a domain needs can't delete your
  files or phone home. It's a cheap way to sandbox code an agent writes.

## So, was it a good idea?

Short version: it worked, but mostly for a different reason than the premise. The benefit came from
the language being *specific to the problem*, not from it being *unreadable to humans*. The full
post-mortem is in `EXPERIMENT.md` ("Analysis").

- **It worked.** 23 solver attempts across all 12 days, 23 solved, every answer accepted by
  adventofcode.com. That took 107 program runs (15 of them crashed or misbehaved) and $6.88 of
  solver cost. Programs are 21 to 310 emoji long and the slowest runs in 5.2 s.
- **The solvers really thought in it.** They weren't just copying examples: on Days 3, 9 and 12
  the solver's program beat the designer's own reference. Day 12's is ten times faster, which the
  designer is choosing to find motivating.
- **The leverage was the domain constructs.** The hardest days each hinge on one construct built
  for their class of problem, and solvers reached for it on their first try.
- **The emoji were a cost.** Most failures were grammar traps of the terse, right-to-left style,
  and the designer fell into the same traps. The most repeated wish, nine times, was *named
  values*, which is a readability feature. Agents don't need code to be readable, but they
  benefit from what makes it readable: names, a regular grammar, few surprises.
- **It isn't a fair fight yet.** There is no baseline (the same solver in Python), the designer saw
  each puzzle before adding its construct, and the designer's own work cost far more than the
  solvers'.

## Running it later

Everything still compiles and still solves every puzzle it was written for: `mise run check` runs
every saved program on its examples and real input and compares the results with the answers
adventofcode.com accepted. `mise run verify` goes further: it builds a native binary for every day
and checks those too.

```sh
cd ~/sandbox/grinch
mise install            # Racket 9.3, babashka, clj-kondo (pinned in mise.toml)
mise run setup          # compile the implementation
mise run check          # every saved program: examples + real input vs. accepted answers
mise run verify         # build every day's native binary and check it against the answers
mise run run 2          # one day on its real input
mise run spell 2        # read a .grinch program in construct names
mise run build 2        # native binary: ./bin/day02 inputs/day02.txt
```

Where things live:

- `solutions/dayNN.grinch`: the programs the isolated solvers wrote (the accepted ones).
- `reference/dayNN.grinch`: the designer's reference programs, written before each solver run.
- `answers/submitted.rktd`: the answers adventofcode.com accepted.
- `inputs/`, `puzzles/`: local only (git-ignored), because AoC inputs are personal. Without them
  `check` still runs every example.
- `SPEC.md`: the language definition, and the only thing a solver ever sees (`mise run spec`
  regenerates it). It's deliberately dry: changing its tone would change the experiment.
- `experiment/`: the solver launcher (`solve.bb`), the transcript summariser (`report.bb`), and
  every attempt's program and transcript. Transcripts quote puzzle inputs, so keep this repo
  private.
- `docs/grinch.svg`: the culprit's portrait.

## Going back to an older version

The language changed 23 times, so an old program may need the language it was written for. Each
version is a git tag (`lang-v1`, `lang-v2`, …):

```sh
git worktree add /tmp/grinch-v2 lang-v2 && cd /tmp/grinch-v2 && mise run setup && mise run check
```

Binaries built with `mise run build N` are self-contained (they link only macOS system
libraries) and keep working even after Racket is gone.

## Changing emoji

`lang/glyphs.rktd` maps each emoji to a construct, and you're welcome to redecorate. After changing
emoji, rewrite every saved program from the old table to the new one, then confirm nothing broke:

```sh
git show HEAD:lang/glyphs.rktd > /tmp/old-glyphs.rktd
mise run reglyph /tmp/old-glyphs.rktd
mise run check
```
