# grinch 💚🎄⭐

Coding agents have ruined Advent of Code. A puzzle that used to take an evening now takes an
agent about a minute. The Grinch stole Christmas. Agents stole Advent of Code.

Grinch is an emoji-only programming language for Advent of Code 2026. An agent designed it and
changed it 23 times as the puzzles got harder. Fresh agents that had never seen it solved every
puzzle in it from its spec alone. No human wrote any of the solutions. No human is expected to
read them either.

## A taste

Day 1 asks for the product of the three most common numbers in a list. The solver wrote:

```
🎆 🐔🥛 🧸🪅 🌛💚🕯️🌜🥨⭐ 🍬
```

which, read right to left, is:

```
product 3 take sort spread ( sub count ) also unique ints
```

It compiles to a native binary, which needs neither Racket nor an explanation:

```sh
racket lang/cli.rkt build 1 && ./bin/day01 inputs/day01.txt
```

## The idea

*Language-oriented programming* says: build a small language that fits the problem, then solve
the problem in it. It is usually too expensive, because someone has to design the language,
implement it, document it and learn it. So nobody does.

Agents make it cheap. Here one agent read each puzzle, named its class of problem (ranges,
shortest paths, linear systems), and added constructs that make that class short. Other agents
learned the result from `SPEC.md` alone, since no training data contains grinch. The premise:
agents now code better than most people, so there is no obvious reason to make them write in
languages designed for people to read.

## Was it a good idea?

It worked. 23 solver attempts, 23 solved, every answer accepted, $6.88 of solver cost. On three
days the solver's program beat the designer's reference; on Day 12 it was ten times faster. The
designer wrote the language.

The benefit came from the language being specific to the problem, not from it being unreadable.
The hard days each came down to one construct built for them (`spans`, `cheapest`, `solve`,
`trek`), and solvers used it on the first try. The emoji mostly caused bugs. The solvers' most
repeated request, nine times, was for named values, which is to say readability.

There is no baseline yet (the same solver in Python), and the designer saw each puzzle before
adding its construct, so this shows the approach is possible, not that it is better.

## More

- `EXPERIMENT.md`: the protocol, every solver attempt, and the full analysis.
- `DESIGN-LOG.md`: what changed in each of the 23 versions, and why.
- `docs/USAGE.md`: requirements, commands, native binaries, older versions, changing emoji.
- `SPEC.md`: the language, as the solvers see it.
