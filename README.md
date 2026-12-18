# grinch

An emoji-only programming language, written in Racket, for Advent of Code 2026. Its purpose is to
test **language-oriented programming with LLMs**: one agent designs the language and keeps evolving
it, and fresh agents that have never seen it solve each puzzle from its spec alone
(`EXPERIMENT.md`). How the language changed and why: `DESIGN-LOG.md`.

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
