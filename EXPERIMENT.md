# Experiment: can an LLM use a language it was never trained on, from the rules alone?

This is the lab notebook. The question: hand a model a language that exists nowhere on the
internet, made entirely of Christmas emoji, plus a few pages of rules. Can it solve Advent of Code
in it? Spoiler: yes, 23 times out of 23. The harder question, whether that was a *good* idea, is
answered with appropriate humility at the end ("Analysis").

**Hypothesis.** A model does not need to have been trained on a language to program in it;
seeing the language's rules is enough. Language-oriented programming then becomes a practical
way to solve problems with LLMs: design a language for the problem domain, hand the model its
spec, and let it write short programs in it.

**Setting.** Advent of Code 2026, solved in grinch: an emoji-only language invented for this
repo, so it is certainly absent from any training data.

## Roles
- **Designer** (an agent working in this repo with the owner): designs and keeps changing the
  language, implements it, and writes `SPEC.md`. Never writes or hints at a day's solution to the
  solver.
- **Solver**: a fresh headless Claude Code session per attempt (`experiment/solve.bb DAY
  [MODEL]`). It sees only the arena: `SPEC.md`, `puzzle.md`, `examples/`, `input.txt`,
  `solution.grinch`, and `./grinch FILE` to run its program. It has no memory of earlier
  attempts and no access to `lang/`, this repo, the web or MCP servers.
- **Owner**: chooses emoji, pastes puzzles and inputs, submits answers to adventofcode.com.

## Isolation
- Arena lives outside the repo (`~/sandbox/grinch-arena/dayNN`), so no AGENTS.md, CLAUDE.md or
  project memory applies.
- `claude -p --restricted`: file tools confined to the arena, settings files ignored.
- Tools: Read, Write, Edit, Glob, Grep, and Bash only as `./grinch …` (`--permission-mode
  dontAsk` refuses everything else). `--strict-mcp-config`: no MCP servers.
- Every attempt's full transcript is kept (`experiment/logs/`); `experiment/report.bb` lists every
  file read and every refused tool call, so a leak would be visible.
- Claude Code auto-allows read-only shell commands (`ls`, `cat`) inside the arena, so the solver can
  read the `./grinch` wrapper, which names the implementation's path. Reads outside the arena should
  be refused by `--restricted`; `report.bb` flags any tool call that mentions a path outside it.
- Known limits: the owner's global `~/.claude/CLAUDE.md` may still load (general preferences, nothing
  about grinch). The spec explains each emoji with an English name and its semantics are
  APL/BQN-like, so the model can lean on trained *concepts*; what it cannot have seen is the
  syntax, the grammar and this particular set of semantics.

## Protocol for each day
1. Owner pastes `puzzles/dayNN.md` and `inputs/dayNN.txt`; designer copies the examples to
   `examples/` with their answers in `examples/answers.rktd`.
2. Designer evolves the language for the puzzle class (see AGENTS.md), regenerates `SPEC.md`
   (`mise run spec`), and keeps all tests and earlier days passing. The designer may write a
   reference solution to check the language can express the day, but the solver never sees it.
3. Run the solver: `experiment/solve.bb N`. Then `experiment/report.bb <log>`.
4. If it fails because the **language or spec** is lacking (its DIFFICULTIES and WISHES
   sections), the designer changes language or spec and runs a fresh solver. Fixes must be
   general, never a hint about the puzzle. Each attempt is recorded.
5. Owner submits the answers. Part 2 is a new attempt with the part-1 program in place.

## Measures (one row per attempt, in the table below)
attempt · model · language version · solved part 1 / part 2 · program runs · failed runs ·
turns · cost · program size (glyphs) · cause of failure (spec unclear / language lacking /
solver error)

The interesting results: how often a fresh solver succeeds on the first attempt, how that
changes as the language grows, which spec changes raised the success rate, and whether
smaller models can do it too.

## Results

| day | part | attempt | model | lang | result | runs (failed) | turns | cost $ | glyphs | notes |
|---|---|---|---|---|---|---|---|---|---|---|
| 1 | 1 | 1 | claude-opus-5-5 | v1 | ✅ example 186276; real input 165807936 (matches reference and an independent check; awaiting submission) | 1 (0) | 5 | 0.10 | 12 | first program run correct; 19 s. Negated counts to sort descending instead of using reverse. Flagged: sort stability unstated, run section named mise. Wished for sort-by-key / descending sort. One combined write+cat call refused (dontAsk) |
| 1 | 2 | 2 | claude-opus-5-5 | v1 | ✅ example 193050; real 302342992 (matches reference) | 4 (0) | 11 | 0.14 | 21 (both parts) | Part 1 kept unchanged. Used the language for exploration: temporarily rewrote both parts to check for ties at the cutoffs. Again flagged count/unique ordering wording; wished for descending sort (2nd time), (item count) histogram, and a debug/trace construct |
| 2 | 1 | 1 | claude-opus-5-5 | v2 | ✅ 4 examples; real 3926 (matches reference and independent check) | 5 (0) | 9 | 0.12 | 26 | First run correct on all examples. Used the new list constants and code/find exactly as the reference does; wrote (d+5) mod 6 instead of the reference's swap trick. Wished for text constants, a right-argument section, and an adjacent-differences primitive |
| 2 | 2 | 2 | claude-opus-5-5 | v2 (unchanged) | ✅ 8 examples; real 6259 (matches reference, brute-force simulation) | 3 (0) | 9 | 0.18 | 59 (both parts) | Deliberate probe: language left without loops/conditionals. Solver independently derived the closed form 6N − 6 + m (the reference's insight, with red mapped to 6 via mod instead of appending 6). It said a stateful loop would have been awkward and that it avoided one. Wished: text constants (2nd), stateful iterate, min with a default for empty lists |
| 3 | 1 | 1 | claude-opus-5-5 | v3 | ✅ 10 examples; real 347 (matches reference, brute force) | 14 (2) | 22 | 0.26 | 51 | First grid puzzle; first failed runs. Both failures were the same modifier-grouping trap the designer also hit (`f also g each` = `(f also g) each`). The crash came from Racket with no grinch position. Final program beats the reference: row products then `with` to shift down (3 products per size, not 4). Wished: tighter binding for a 2-modifier's right operand, a shift primitive, char/number comparison without code |
| 3 | 2 | 2 | claude-opus-5-5 | v5 | ✅ 17 maps × 2 parts; real 1579 (matches reference, brute force) | 9 (5) | 21 | 0.58 | 222 (both parts) | Hardest so far. Did not use the new grid positions: generalised its part-1 shift method to 4 non-negative corner offsets per side vector (1.4 s). Failures, mostly the language's fault: plain text in a `💌` comment was rejected (bug: spec says ignored); `drop` past the end crashed; a part-2 error hid part 1; `sum` of a number errored; one grouping mistake of its own. Wished: left-identity function, bounds-safe drop / shift, nested list constants, text in comments |
| 4 | 1 | 1 | claude-opus-5-5 | v7 | ✅ 6 examples (16); real 8019 (matches reference, brute force) | 2 (0) | 10 | 0.18 | 48 | Periodic-pattern puzzle (smallest period consistent with wildcards). Used the new `group` exactly as designed, did not need the new `across` (filtered periods with `swap keep` instead), and used v6's `left`. Same idea as the reference. Wished: char/string constants (3rd), first-index-where, all, dyadic fork |
| 4 | 2 | 2 | claude-opus-5-5 | v8 | ✅ both examples; real 1561 (matches reference, brute force) | 2 (0) | 8 | 0.14 | 62 (both parts) | Same check on one 20,000-char barcode. Saw that filtering every candidate period would be too slow and switched to the new `seek` (stops at the first match) unprompted; 5.1 s, same as the reference. Joined lines as code-point lists because the spec does not say whether `concat` joins strings. Wished: string join / flatten text, char literals (4th), a lazy "first n such that" |
| 5 | 1 | 1 | claude-opus-5-5 | v9 | ✅ example 4268; real 27059 (matches reference, brute force) | 2 (0) | 6 | 0.26 | 101 | First "interpreter" puzzle: six kinds of button, a 3-step reachability search. Used the new branches (`🎋`) for both dispatch by number and as a fork, plus `digits`/`undigits`/`replace`, `table` and `power`, all from the spec, and was right on its first run. Classified buttons with its own weighted sum of marker characters (the reference uses `find`). Wished: branches that also receive x when chosen by number, a one-item list constant, char literals (5th), flat-map |
| 5 | 2 | 2 | claude-opus-5-5 | v10 | ✅ example 35332647; real 41879145 (matches reference, brute-force BFS) | 2 (0) | 6 | 0.21 | 166 (both parts) | Closure under the buttons with a 4-digit cap. Used `fixpoint` on the reachable set (0.5 s). Did not use the new `by`: built the cap as a pair indexed by a comparison (`pick swap with`). Same structure as the reference otherwise. Wished: if/else on a condition (the cap would be one), a built-in reachable-set / BFS closure, helpers with parameters |
| 6 | 1 | 1 | claude-opus-5-5 | v11 | ✅ example 6; real 787 (matches reference, brute force) | 3 (1) | 11 | 0.20 | 41 | First graph puzzle: find the centre of a grid given only its wiring. Used the new `graph`, `nodes`, `next`, `bfs` and found the same corner trick as the reference (degree-2 nodes, minimise the farthest corner). One failure: `across` with the graph on the list side, and the error did not say a list was needed (now it does). Also tripped on `ints` reading `7-8` as 7, −8 (no failure: it saw −8 and fixed it with abs). Wished: split on a character / unsigned ints, argmin/argmax, eccentricity or all-pairs distances |
| 6 | 2 | 2 | claude-opus-5-5 | v12 | ✅ example variant (12 22); real 32,50 (matches reference, brute force over 8 orientations × spacings) | 3 (0) | 10 | 0.37 | 191 (both parts) | Place the grid by three given coordinates (unknown rotation, reflection and spacing). Built lattice coordinates from two corners' BFS distances as positions, then solved the affine map by Cramer's rule with cross products made from `flip`, `mul`, `parts`; more general than the reference (which tests mirrored vs not with `by` and divides positions). Checked the example by editing constants. Wished: chunks, re/im/cross as functions, let-bindings, program parameters |
| 7 | 1 | 1 | claude-opus-5-5 | v13 | ✅ example (10185 13797); real 18890,14567 (matches reference, brute force) | 3 (1) | 8 | 0.30 | 104 | Resolve named locations defined in terms of each other (a spreadsheet-like fixpoint). Used the new text constant (🇸🇭🇴🇻🇪🇱), `dict` and `at`, `by` on word count, and dyadic `fixpoint`, the same design as the reference; kept coordinates as (x y) lists instead of positions. Relied on absent keys giving the empty list, which then empties the sum. One failure: `G box across` parsed as `G (box across)`; the error ("by: the selector gave -2") was far from the cause. Wished: dyadic fork or named arguments (again), an empty-list constant, an explicit "if empty" |
| 7 | 2 | 2 | claude-opus-5-5 | v14 | ✅ real 10034,12343 (matches reference and an independent exact elimination; the example has no X) | 4 (0) | 17 | 0.26 | 197 (both parts) | X is never defined; it only appears as one end of a midpoint whose other end is unknown, so forward (and backward) propagation cannot find it, only solving the system can (X = QJWK). Turned each statement into an equation (vars coefs const) and called the new `solve`; spotted the X = QJWK link itself. Caveat: `solve` was designed after reading this puzzle, so it does most of the work; it is general (any linear system over numbers or positions) but this row tests reading its spec more than inventing the method. Wished: negative literals, a constant-function form, pattern-based parsing, named fields |
| 8 | 1 | 1 | claude-opus-5-5 | v15 | ✅ example dceacbed; real wwqbhmqjcgmbhjcg (matches reference, brute force) | 2 (0) | 9 | 0.20 | 63 | String-growing simulation. Used the new `until` loop with state (string, step counter) and `concat` joining characters into text. Read the reversed slice with a descending `range` (2n down to n) instead of reverse; reads the password with `pick` on an index range. Wished: dyadic fork / named arguments (4th time), a slice function, a loop with a built-in step counter |
| 8 | 2 | 2 | claude-opus-5-5 | v16 | ✅ example edebcaac; real hjcmgwqbhjjqmgwq (matches reference and a position-tracing check validated against brute force) | 3 (1) | 10 | 0.26 | 186 (both parts) | Position 10¹⁴: the string cannot be built. Traced each position back to the seed with `until`, finding the step that wrote it with the new `bisect` on triangular numbers, the same method as the reference, with its own offset algebra (negative offsets read from the seed's end). One failure: `pick` crashed on text with negative indices (a language gap, fixed in v16 after the run). Wished: right sections, a power/exponent notation for big constants, named values (5th time), dyadic fork, `pick` on text |
| 9 | 1 | 1 | claude-opus-5-5 | v17 | ✅ examples 290521, 50104, 1853455; real 7963537566 (matches reference and an arc-consistency brute force) | 11 (0) | 18 | 0.59 | 130 | Constraint propagation on a grid. Used the new `near` with a fixpoint, but chose its own, better state: per cell and direction 1 connected / −1 not / 0 unknown, with a "two known decide the rest" rule; 0.7 s against the reference's 2.1 s (which keeps candidate shape sets). Used `solve` unprompted to test whether global reasoning deduces more than local (it does, and the puzzle's own example rules that reading out), so it settled the puzzle's ambiguity with the language. Wished: character constants beyond A–Z, a lookup table with default, negative and nested constants, a per-cell modifier (`each each` everywhere), a grid of positions |
| 9 | 2 | 2 | claude-opus-5-5 | v18 | ✅ examples 662985, 50104, 2663193; real 8696103807 (matches reference and an independent edge-based loop solver; no guessing needed) | 14 (0) | 22 | 0.42 | 286 (both parts) | Single closed loop through every cell (a Hamiltonian cycle). Added the "no early loop" rule with the new `comps` on a graph of joined cells, alternating it with its part 1 fixpoint, so it only ever looks at consistent states (I hit an inconsistency in my own reference by interleaving the rules). Verified with temporary output that no edge stayed undecided and the result is one loop. 2.3 s vs reference 4.2 s. Wished: negative constants, a grid of positions, grid connected components, dyadic fork, a debug print, punctuation constants |
| 10 | 1 | 1 | claude-opus-5-5 | v19 | ✅ example 48384; real 53528903680 (matches reference and a subset-DP brute force) | 2 (0) | 9 | 0.20 | 64 | Robots to distinct shelters with fewest moves: maze BFS (new `lattice` + `bfs`) and min-cost matching (new `assign`). Argued correctly, unprompted, that the no-sharing rule adds no cost (interchangeable robots swap targets). Turned unreachable (−1) into a huge cost with `mod`, neater than the reference's penalty. Wished: symbol constants, a distance matrix between chosen nodes, bfs as a map, an "impossible" cost for assign |
| 10 | 2 | 2 | claude-opus-5-5 | v20 | ✅ example 11424; real 1182799800 (matches reference, an A* check with exact pair bounds, and plain joint BFS on four of five regions) | 6 (2) | 18 | 0.42 | 330 (both parts) | Broadcast moves: shortest word that parks every robot at once, a search over joint states (17¹² for the 12-robot region, so plain BFS is hopeless). Used the new `trek` (A*) with the same bound as the reference (largest remaining maze distance) and checked the separate-maze structure itself. Failures: a constant bound to the wrong term, then `n trek h spread` binding as `n trek (h spread)`, which surfaced as an internal hash-ref error (now a readable `at` error). Wished: a left-only `with`, lookup with default, four-direction constant, local names |
| 11 | 1 | 1 | claude-opus-5-5 | v21 | ✅ example 3545; real 14658510 (matches reference and a direct simulation) | 2 (0) | 6 | 0.22 | 85 | A one-register program with conditional instructions: a fold over lines choosing each effect with `by`. Used the new negative constant immediately (`-1 pick` for "the last number on the line") and `count` of the codes of `<`/`>` read as binary digits to number the condition kind, an idiom of its own. Wished: constant functions, punctuation literals, dyadic fork, pattern matching on text, named arguments |
| 11 | 2 | 2 | claude-opus-5-5 | v22 | ✅ example 40; real 152958759747578 (matches reference and an independent backward interval solver whose 90,270 intervals were checked at their midpoints and just outside both edges) | 2 (0) | 8 | 0.30 | 268 (both parts) | Count every starting value that ends at 2026: run the program backwards on the set {2026} kept as integer ranges. Used the new `spans` (normal form and intersection) exactly as intended, with ±10^20 for infinity; same method as the reference. Wished: infinite or open-ended ranges, span complement/difference, span size, nested list constants, symbol literals |
| 12 | 1 | 1 | claude-opus-5-5 | v23 | ✅ example 19472200 (and 40 with no expansions); real 1085297495212580 (matches reference and an independent hierarchical checker that agrees with brute-force BFS at every depth it can reach: example 0–4, real 0–2, up to a 6859×6859 map) | 8 (3) | 19 | 0.97 | 255 | A map expanded recursively eight times (19¹⁰ cells across): summarise each room as shortest distances between its middle doors and build each level from the one below with weighted shortest paths. Used the new `cheapest` (Dijkstra) and found the same method as the reference independently; its program is 10× faster (0.29 s against 3.4 s). It also checked the middle-door assumption itself. Failures: an off-by-one from `paragraphs` keeping a newline after two blank lines (fixed in v23), then a misplaced bracket around a 1-modifier. Wished: a two-argument fork with many branches, named values, split into chunks, character constants, all-pairs distances, a pass-through debug print |

## Analysis: was this a good idea?

(Or: what the robot in the README would say if you could get it to stop grinning.)

Written at the end of the run (all 12 days, language v23). The numbers come from the table above.

### What the run shows

- **A model can program in a language it was never trained on, from the spec alone.** 23 of 23
  attempts solved their part. The only Claude Code sessions involved were the solver's: one per
  attempt, each with the spec, the puzzle and a runner.
- **Reliability held as the puzzles got harder.** 107 program runs, 15 failed (14%). Days 1, 2, 4, 5,
  9 and 11 had no failed runs. The failures cluster on Day 3 (7 of them), Day 10 part 2 (2) and
  Day 12 (3).
- **The solvers reasoned in the language, not by pattern-matching examples.** The spec has one
  worked example, from a 2024 puzzle. Solvers found idioms nobody had shown them, and their programs
  were better than the designer's reference on Days 3 (fewer grid operations), 9 (a better state
  representation, 3× faster) and 12 (10× faster).
- **The feedback loop worked.** Most failures traced back to the language or its spec, not the
  solver: modifier binding, sections taking two arguments, `pick` on text, `paragraphs` with two
  blank lines. Each was fixed generally, and later solvers stopped hitting it.

### Where the benefit came from

The hardest days each turned on one construct designed for their class of problem:

| day | class | construct |
|---|---|---|
| 7.2 | linear system | `solve` |
| 8.2 | search for a threshold | `bisect` |
| 10 | matching and state-space search | `assign`, `trek` |
| 11.2 | sets of integer ranges | `spans` |
| 12 | weighted shortest paths over a recursive tiling | `cheapest` |

With the construct in place, each of these programs is a few lines and the solver used the
construct on its first attempt. That is the language-oriented-programming effect, and it would
carry over to a readable language or to a library in a familiar one.

### Where the emoji hurt

- **Grammar traps.** The tacit, right-to-left style with modifiers caused most failures, and the
  designer fell into the same traps writing the references. Examples: `f also g h` binding as
  `(f also g) h`, a 1-modifier after a group, a constant after `also`, and a text "T" where a
  character was needed.
- **Plumbing.** Passing two or three values through a pipeline (pack a pair, `spread`, `pick`) was
  the main source of length and confusion. The most repeated wish was named values or a fork with
  two arguments (9×); next came symbol constants such as `.` and `#` (7×).
- **No priors.** A model knows Python's idioms, pitfalls and libraries. Here it had only the spec,
  so every unclear sentence became a failed run.
- **Tokens.** An emoji is several bytes and usually more than one token, so "short" programs are
  not short in tokens. This was not measured.

So the premise, "agents don't need languages built for humans", holds only in part. The agents did
not need the code to be readable, but they benefited from what makes code readable: names, a
regular grammar, few surprises. Those features serve whoever is reasoning about the code, human or
model.

### Confounds

- **No baseline.** The same model would very likely solve these puzzles in Python. The run shows
  the approach is possible, not that it is better.
- **The designer saw each puzzle first.** Constructs like `solve`, `spans` and `cheapest` were
  added after reading the puzzle that needed them, and the designer wrote a working reference
  before each solver run. They are general (each covers a common class of AoC problem), but part of
  the method was in the language before the solver arrived.
- **Cost accounting.** The solvers cost $6.88 in total. The designer's work (designing,
  implementing, testing, writing the references, verifying answers independently) was not metered
  and cost far more. Designing a language only pays off when the problem class recurs often enough
  to spread that cost.
- **Same model.** Designer and solver were both Claude Opus 5.5.
- **Familiar concepts.** The spec names every emoji in English, and the semantics are APL/BQN-like,
  so the solver could lean on trained concepts. Only the syntax and this combination are new.

### What a fair test would need

1. **A Python baseline.** The same harness, puzzles and model, with Python instead of grinch.
   Compare success, failed runs, turns, cost, tokens and run time.
2. **A spelled variant.** grinch with construct names instead of emoji, to separate the effect of
   the domain constructs from the effect of the emoji.
3. **A smaller solver model** (`experiment/solve.bb N haiku`), to see whether a good spec lets a
   weaker model do what it couldn't in a general-purpose language.
4. **Fresh puzzles.** Freeze the language and solve puzzles the designer never saw (another AoC
   year), so the constructs can't encode a known solution.

### Verdict so far

As a demonstration, it was a good idea. It shows that agent-designed, single-purpose languages are
viable: a model learns one from a ~200-line spec and uses it reliably, even on hard puzzles. As an
argument for *unreadable* notation, the evidence points the other way: the emoji added cost and
failures with no measured benefit. The promising version keeps the agentic part (the agent designs
the vocabulary for the problem class and refines it from solver feedback) and gives the language
readable names, local bindings and a regular grammar. That could be a new language, or an embedded
DSL in a language the model already knows. Tests 1 and 2 above would settle how much each part
contributes.

