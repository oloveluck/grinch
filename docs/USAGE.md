# Using grinch

## Requirements

Racket 9.3, the full distribution from racket-lang.org. Minimal Racket lacks a library grinch
uses (`data/heap`). The solver harness in `experiment/` also needs [babashka](https://babashka.org)
and the `claude` CLI; nothing else does.

If you use [mise](https://mise.jdx.dev), `mise install` installs the pinned versions, and
`mise run <command>` is a shortcut for `racket lang/cli.rkt <command>` (`mise tasks` lists them).

## Commands

```sh
raco make lang/cli.rkt            # compile the implementation
racket lang/cli.rkt check         # every saved program: examples + real input vs. accepted answers
racket lang/cli.rkt verify        # build every day's native binary and check it against the answers
racket lang/cli.rkt run 2         # one day on its real input
racket lang/cli.rkt example 2     # one day on its examples
racket lang/cli.rkt stats         # program size and run time per day
racket lang/cli.rkt spell 2       # a .grinch program in construct names
racket lang/cli.rkt glyphs        # every construct and its emoji
racket lang/cli.rkt spec          # regenerate SPEC.md
racket lang/cli.rkt build 2       # native binary bin/day02
raco test tests                   # the unit tests
```

`check` and `verify` compare against `answers/submitted.rktd`, the answers adventofcode.com
accepted. Without the real inputs, `check` still runs every example.

## Native binaries

`build N` compiles `solutions/dayNN.grinch` to a Racket module in `build/`, then `raco exe` turns
it into `bin/dayNN`. The binary links only macOS system libraries and runs without Racket
installed. It reads the input file named on the command line, or standard input, and prints
`part 1: …` and `part 2: …`.

```sh
./bin/day01 inputs/day01.txt
./bin/day01 < inputs/day01.txt
```

## Where things live

- `solutions/dayNN.grinch`: the programs the isolated solvers wrote (the accepted ones).
- `reference/dayNN.grinch`: the designer's reference programs, written before each solver run.
- `answers/submitted.rktd`: the answers adventofcode.com accepted.
- `examples/`: example inputs from the puzzle text, with their answers in `answers.rktd`.
- `inputs/`, `puzzles/`: local only (git-ignored), because AoC inputs are personal.
- `SPEC.md`: the language definition, and the only thing a solver sees. Generated from
  `lang/registry.rkt` and `lang/glyphs.rktd`; deliberately dry, since its tone is part of the
  experiment.
- `lang/`: the implementation (lexer, parser, compiler, primitives).
- `experiment/`: the solver launcher (`solve.bb`), the transcript summariser (`report.bb`), and
  every attempt's program and transcript. Transcripts quote puzzle inputs, so keep this repo
  private.

## Older versions of the language

The language changed 23 times, so an old program may need the version it was written for. Each
version is a git tag (`lang-v1` … `lang-v23`):

```sh
git worktree add /tmp/grinch-v2 lang-v2
cd /tmp/grinch-v2 && raco make lang/cli.rkt && racket lang/cli.rkt check
```

## Changing emoji

`lang/glyphs.rktd` maps each emoji to a construct. After changing it, rewrite every saved program
from the old table to the new one, then check nothing broke:

```sh
git show HEAD:lang/glyphs.rktd > /tmp/old-glyphs.rktd
racket lang/cli.rkt reglyph /tmp/old-glyphs.rktd
racket lang/cli.rkt check
```
