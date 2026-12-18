# Design log

How the grinch language changed, puzzle by puzzle, and why. Newest last.

Think of it as a baby book. grinch was born on the morning of 18 December 2026 as 64 constructs
and a vague plan, and grew up over twelve puzzles into 113. Along the way it learned to count to
negative numbers (v21), to walk a maze with a friend (v19), to do algebra (v14) and to find the
cheapest way across a building 19¹⁰ cells wide (v23). Each entry says what the puzzle demanded,
what changed, and why. Some entries are the language fixing a mistake its users kept tripping
over; those are the most honest ones.

## v0: the starting core (2026-12-18, before Day 1)

**Model.** A tacit array language read right to left. Writing functions next to each other
makes a pipeline (`f g h` = f∘g∘h). A number in front of a term fixes its left argument
(`3 mod each`). Modifiers bind tighter than pipelines, left to right. Line 1 is part 1, line
2 part 2; `slot is …` defines a helper.

**Why this shape.** AoC inputs are text that is parsed, reshaped and reduced, which is what
pipelines say directly. Single-glyph tokens suit point-free code: no variable names to spend
glyphs on.

**Constructs (64).** 6 parsing, 12 arithmetic/comparison, 15 list, 8 1-modifiers,
3 2-modifiers, 10 digits, 6 helper slots, 4 structure. Monadic and dyadic uses share one
glyph where they are one idea (zip: transpose / pair up; windows: pairs / runs of n).

**Benchmark.** AoC 2024 Day 1, as a known puzzle: 11 glyphs per part
(`sum mod sub spread each zip sort each zip ints lines`).

**Known gaps** (expected to be needed as puzzles harden): conditionals and recursion,
maps/sets, grid coordinates and neighbours, graph search (BFS/Dijkstra), memoisation,
cycle detection, intervals, character literals.

## v1: Day 1 "Dusty Shed" (frequency ranking)

**Puzzle class.** Rank items by how often they occur, then combine the top few.

**Gap.** Monadic `count` returned (item count) pairs: frequency data in a shape nothing else
consumes. Sorting by frequency needed pairs to be taken apart again.

**Change.** Monadic `count` now returns the counts *lined up with `unique`*. Two parallel lists
compose with what already exists: `count also unique` gives (counts items), and `sort spread`
(dyadic sort: order y by keys x) ranks items by frequency. No new construct was needed; one was
made more general.

**Emoji.** The designer's proposed table became live (the owner may override any line) (`lang/glyphs.rktd`), so solvers can write programs.

**Reference.** `product 3 take reverse sort spread count also unique ints`:
🎆🐔🥛🦌🧸🪅🕯️🥨⭐🍬 (10 glyphs). Ties in frequency are broken arbitrarily; the puzzle does not say.

**Process.** Reference solutions moved to `reference/` so `solve.bb` never copies one into the
solver's arena.

**Solver attempt 1 (first try, 1 run, $0.10).** Wrote `product 3 take sort spread (sub count) also
unique ints` (12 glyphs): it sorted by *negated* counts rather than reversing, an idiom the spec
never showed. Spec fixes from its report: `sort` is now documented as stable; the run section no
longer names designer-only commands. Its wishes (sort by a key function, descending sort) are
candidates for a later version, to add once a puzzle needs them rather than on one request.

**Part 2 (least common three): no language change needed.** The part-1 pipeline without the
negation. Solver attempt 2 solved it first try (4 runs, 0 failed, $0.14) and used grinch itself
to check for ties. Spec fix: `count`'s doc now states the alignment with `unique` outright (asked
twice). Open requests, with counts: descending sort ×2, (item count) histogram ×1,
debug/trace ×1.

## v2: Day 2 "Fulminating Farmland" (cyclic distances over a symbol alphabet)

**Puzzle class.** Map symbols to positions in a fixed alphabet, then fold over successive
positions with modular arithmetic.

**Gaps.** (1) No constants beyond single numbers: an emoji-only language cannot contain the
text `roygbv`. (2) No way between characters and numbers. (3) No index-of.

**Changes.**
- *List constants* (grammar): numbers separated by spaces form one list constant, usable
  wherever a number fixes a left argument (`1 2 3 f`). Adjacent digits still form one number.
- *`code`*: character ↔ Unicode code point (pervasive). Together with list constants this is
  how any text constant is written: `114 111 121 103 98 118` is `roygbv`.
- *`find`*: `x find y` = index of y in x (length of x if absent), pervasive over y; monadic =
  indices of truthy items (APL ⍳ and ⍸ in one glyph).
- `chars` now ignores the trailing newline, like `lines`.

**Reference.** `sum 1 add 6 mod 1 sub swap sub swap spread each windows 0 concat
114 111 121 103 98 118 find code chars` (24 glyphs).

**Solver attempt 1 (first try, 5 runs, 0 failed, $0.12).** 26 glyphs; same structure as the
reference, with (d+5) mod 6 in place of the reference's `1 sub swap`. Requests so far:
descending sort ×2, text constant ×1, right-argument section ×1, adjacent differences ×1,
(item count) histogram ×1, debug/trace ×1. The emoji-only rule rules out quoted text, but a
right-section and a differences primitive are general and likely to recur.

**Part 2 (greedy rearrangement): no language change, on purpose.** The natural solution is a
stateful greedy loop, which v2 cannot express (no conditionals, no update-at-index). But the
greedy has a closed form, 6(N−1) + m, with m the smallest non-red index present (or 6). The
reference is `add spread (6 mul 1 sub swap length) also (min 6 concat 0 lt keep) …indices`.
Left unchanged to see whether a solver finds the insight from the spec alone.

**Solver attempt 2 (first try, 3 runs, 0 failed, $0.18):** it found the same closed form on
its own and noted it had avoided writing a loop. Lesson: a language without loops pushed the
solver to the mathematical solution, but harder days will not always have a closed form, so a
stateful iteration construct is the strongest candidate for v3. Open requests: text constants
×2, descending sort ×2, stateful loop ×1, right-argument section ×1, adjacent differences ×1,
min/max default for empty lists ×1, histogram ×1, debug/trace ×1.

## v3: Day 3 "Foggy Forest" (squares in a grid)

**Puzzle class.** Count patterns in a 2-D grid by comparing it with shifted copies of itself.

**Gaps.** Shifted copies have different sizes, and `mul` refused lists of different lengths.
`x f (x g y)` (needing x twice) had no tacit form. A whole grid could not be held fixed
in a `table`.

**Changes.**
- *Pairing stops at the shorter list* (semantic change): pervasive functions, dyadic `each` and
  dyadic `zip` pair items up to the shorter length. Comparing a list with a shifted copy is now
  `x f (k drop x)`; on grids, operations work on the top-left overlap.
- *`with`* (2-modifier, J's hook): `x (f with g) y` = x f (x g y); monadic y f (g y).
- *`box`*: monadic (y); dyadic the pair (x y).

**Reference.** A helper multiplies the grid by its row-shifted, column-shifted and diagonally
shifted copies; `table` runs it for every size: 41 glyphs, 45 ms on 141×141.

**Solver attempt 1 (solved, 14 runs, 2 failed, $0.26).** Its program is better than the
reference: (rows × column-shifted rows), then `with` to multiply by the same thing k rows
down, which is 3 products per size, not 4. Both failed runs, and one bug in the designer's own reference, were the
same trap: modifiers bind left to right, so `id also drop each` is `(id also drop) each`.
Two independent hits on the same rule are evidence to change it (v4).

## v4: grammar and errors, from the Day 3 evidence

- *A 2-modifier's right operand keeps its own 1-modifiers*: `f also g each` is now
  `f also (g each)`; `(f also g) each` needs brackets. Both the designer's reference and the
  solver had written the first form meaning the second. All earlier solutions read the same
  under both rules (the regression suite confirms it).
- *Run-time errors name constructs*: every primitive and modifier records its emoji and name
  in a continuation mark; an error reads e.g. `error in 🎅 add ← inside 🪅 spread: arity
  mismatch` instead of a Racket file position. No measurable slowdown (Day 3: 40 ms).
- Spec now states: the sum of an empty list is 0 and its product 1, and how `eq` and `lt` treat
  values of different kinds.

## v5: Day 3 part 2 (rotated squares): grid positions as Gaussian integers

**Puzzle class.** Geometry on grid positions (rotations, displacements, membership).

**Change.** A position is one value, the Gaussian integer r + c·i. `add`, `sub`, `mul` already
work on it; `find` treats it as a whole value.
- Monadic `find` on a grid returns the positions of its truthy cells.
- *`turn`*: a quarter turn clockwise on screen (× −i); dyadic: x quarter turns.
- *`parts`*: position → (row col); dyadic `r parts c` → r + c·i.
- Ordering compares positions by row, then column.

**Reference.** For every ordered pair of trees (b, a), w = turn(a − b); count pairs where
a + w and b + w are trees, then (total − n) / 4. Six helpers, 1.3 s on 1,424 trees (a 2-million
entry table). A mutation test showed the examples cannot tell the turn direction apart
(squares are found either way); only the unit test for `turn` catches it.

**Solver attempt 2 (solved, 9 runs, 5 failed, $0.58).** It did not use positions: it extended
its part-1 shift method to four non-negative corner offsets per side vector, which was as fast.
A fresh solver builds on what already works; a new concept in the spec is not automatically
adopted. Most failures were defects in the language, fixed in v6.

## v6: robustness, from the Day 3 part 2 failures

- A `💌` comment now ignores everything after it, plain text included (the lexer used to reject
  non-emoji before seeing the comment: a bug against the spec).
- `take`/`drop` clamp counts larger than the list (drop too many → empty list).
- An error in one part is printed as that part's result; the other part still runs.
- `sum`, `product`, `min`, `max` of a single value return it.
- New *`left`* 🧑‍🎄: dyadic x (the left argument). Asked for twice; the reference had used
  the `id swap` trick for it.
Requests still open: nested list constants (×1), text constants (×2), shift-with-fill (×1),
descending sort (×2), histogram (×1).

## v7: group and across (Day 4)

Day 4 part 1: find the smallest period of a string with wildcards: the positions with the same
index mod p must agree on their known characters. The language lacked a way to collect items by
a key, and a way to map over one argument with the other fixed.
- New *`group`* ⛪: `keys group values` collects values by key, one list per distinct key, in
  the order of `unique keys` (lines up with `unique` and `count`). Monadic: equal items together.
- New 1-modifier *`across`* 🎠: `xs f across y` = f(x, y) for every x, with the whole y.
- Tried and reverted: APL-style extension of one-item lists in pairing. It broke the Day 3
  reference (shifted grids can be one row), so the explicit `across` replaced it.
Stats: day 4 = 48 glyphs, 36 ms. Solver: first try, 2 runs, 0 failures.
Requests still open: text constants (×3), first-index-where (×1), all (×1), dyadic fork (×1),
descending sort (×2), nested list constants (×1).

## v8: seek (Day 4 part 2)

Part 2 runs the period search on one 20,000-character string; the answer is 1561, so testing
every candidate with `keep` would do ~13× more work than needed.
- New 1-modifier *`seek`* 🔦: the first item of a list for which f holds (dyadic: f x y_i), or
  the empty list. It stops at the first match. It also answers the "first index where" request.
Stats: day 4 = 62 glyphs, 5.1 s (part 2). Solver: first try, 2 runs, 0 failures.
Next candidates: char/text constants (×4), string join / document `concat` on strings, all (×1),
dyadic fork (×1), a faster period check (5 s is the slowest day so far).

## v9: branches, digits, replace (Day 5)

Day 5 is a tiny interpreter: parse six kinds of button, apply them to digit strings, and collect
the numbers reachable in 3 presses. The language had no way to choose behaviour by data.
- New structure *`alt`* 🎋 inside a group: `( f alt g alt h )`. Monadic: the list of every
  branch's result (so `F spread ( g alt h )` is the long-requested fork). Dyadic `k (…) y`:
  branch k applied to y alone, the others never run. One construct gives both case
  dispatch and forks.
- New *`digits`* 🔢 / *`undigits`* 🧮 (any base, default 10) and *`replace`* 🔁 (items or runs).
Stats: day 5 = 101 glyphs, 0 ms. Solver: first try, 2 runs, 0 failures.
Next candidates: branches that also get x when chosen (asked ×1), one-item list constants
(×2 incl. Day 3), char/text constants (×5), flat-map (×1), all (×1).

## v10: by (Day 5 part 2)

Part 2 asks for every number reachable with any number of presses, where a press that would
exceed four digits does nothing: a closure (`fixpoint`) with a conditional cap.
- New 2-modifier *`by`* 🪄: `( f alt g ) by p` runs the branch numbered p(args) on the same
  arguments, so the chosen branch sees both x and y (the Day 5 solver's wish). It is the
  language's if/else: `( else alt then ) by condition`.
- Harness: `report.bb` counted only commands starting with `./grinch`, missing `cd …; time
  ./grinch`; it now matches `./grinch` anywhere and skips refused commands. Recounting every
  earlier log gives the numbers already in the results table.
Stats: day 5 = 166 glyphs, 0.5 s. Solver: first try, 2 runs, 0 failures; it did not use `by`.
Next candidates: a reachable-set / BFS closure (×1), if/else spelled more directly (the solver
did not find `by` as one), helpers with parameters (×1), char constants (×5), flat-map (×1).

## v11: graphs (Day 6)

Day 6 gives only the wiring of a square grid of lights and asks for the centre light: the
first graph puzzle. The language had no graph value and no search.
- New value: a **graph** (node → sorted neighbours), one value rather than a list.
- New *`graph`* 💡 (rows `node n1 n2 …`, undirected; dyadic truthy x: directed), *`nodes`* 🪩
  (sorted; per-node results align with it), *`next`* 🧵 (neighbours), *`bfs`* 🐾 (steps from a
  node or nearest of several, aligned with `nodes`, −1 if unreachable).
- `across` now says when its list side is not a list (the solver's one failure).
Stats: day 6 = 41 glyphs, 7 ms. Solver: 3 runs, 1 failure.
Next candidates: argmin/argmax (×1), unsigned ints or split on a character (×1, `ints` reads a
separator dash as minus), all-pairs distances / eccentricity (×1), char constants (×5).

## v12: flip, position division, more helper names (Day 6 part 2)

Part 2 places the grid by the coordinates of three lights: find the rotation, reflection,
spacing and shift, then map light 2026.
- New *`flip`* 🪞: mirror a position (conjugate). With `turn` it gives every grid symmetry.
- `div` on positions: exact quotient, each part floored, so one position can be divided by
  another (the reference solves the map as `Q1 + S2·R4 ÷ R2`).
- Helper names G–L (🦃🐑🐇🦔🐈🐕): the reference needed 11 helpers. The solver used 11 too.
Stats: day 6 = 191 glyphs, 7 ms. Solver: 3 runs, 0 failures; it chose Cramer's rule instead.
Next candidates: let-bindings or named arguments (×1, programs this long pass tuples through
nested forks), chunks (×1), negative and nested constants (×2), program parameters (×1).

## v13: text constants and maps (Day 7)

Day 7 resolves named locations defined by absolute coordinates, offsets from other locations
and midpoints, in any order with redundant and dangling statements: a fixpoint over a map
from names to positions, ending with a lookup by name.
- **Text constants**, the most requested feature (×5): regional-indicator letters 🇦…🇿 are the
  capitals A–Z, adjacent letters form one string. They behave like number constants.
- **Maps**: new *`dict`* 🧾 (pairs, or keys and values) and *`at`* 🧵, which replaces `next`:
  a graph is the map node → neighbours, so one lookup serves both. An absent key gives the
  empty list, and arithmetic on the empty list gives the empty list, so unknowns propagate.
  `nodes` now lists the keys of any map.
- Spec rule kept: the text-constant example uses NOEL, not a puzzle word.
Stats: day 7 = 104 glyphs, 25 ms. Solver: 3 runs, 1 failure (modifier binding).
Next candidates: named arguments or a dyadic fork (asked on days 3, 6, 7: the main remaining
pain), an empty-list constant (×1), errors that point at the parse when a modifier grabs a
short operand.

## v14: solve, and bracketed operands (Day 7 part 2)

Part 2 asks for a location that no statement defines; it only appears in a midpoint whose
other end is unknown, so neither forward nor backward propagation finds it. It is determined
only by the system as a whole (two midpoints share an end, which cancels).
- New *`solve`* 🧩: exact Gaussian elimination. Equations are lists (vars coefs const);
  constants may be positions, so one call solves both coordinates; the result is a map of
  the determined variables (free ones are absent), and contradictions are an error. Linear
  systems recur in AoC (button/claw machines, hailstone fits), so this is a class-level tool.
- Grammar: a bracketed right operand of a 2-modifier is complete; 1-modifiers after it apply
  to the whole term (`F by (p) each` = `(F by (p)) each`). I fell into the old reading twice
  (days 5 and 7). Unbracketed operands keep the v4 rule. Every saved program still checks.
- Spec: text constants were still described as impossible in rule 2; fixed.
Stats: day 7 = 197 glyphs, 35 ms. Solver: first try, 4 runs, 0 failures.
Next candidates: negative literals (×2), named arguments / local bindings (days 3, 6, 7),
pattern-based parsing (×1), a constant-function form (×1).

## v15: until, and text joining (Day 8)

Day 8 grows a string by appending reversed slices of itself until it is long enough, then
reads a slice: a loop whose length is not known in advance.
- New 2-modifier *`until`* ⏳: `f until p` steps f until p holds (tested before each step);
  dyadic passes x to both. This is the general loop solvers asked for on Day 2.
- `concat` of a list of characters and strings joins them into one string.
Stats: day 8 = 63 glyphs, 0 ms. Solver: first try, 2 runs, 0 failures.
Open, and now asked four times: a dyadic fork or named arguments. Also a slice function, a
loop counter.

## v16: bisect, and text in pick and length (Day 8 part 2)

Part 2 reads the password at position 10¹⁴, so the string can never be built: each position
is traced back through the step that wrote it until it lands in the seed. Finding that step
is "least n with T(n) > q": a monotone search over an astronomically large range.
- New 1-modifier *`bisect`* 🔭: the least integer n ≥ y where a monotone test holds,
  by doubling then halving (O(log n) tests). Binary search on the answer recurs in AoC.
- `length` counts the characters of a text; `pick` works on text (a list of indices gives a
  text). The solver crashed on the latter; fixed after its run.
Stats: day 8 = 186 glyphs, 24 ms. Solver: 3 runs, 1 failure (pick on text).
Open, by count: named values / dyadic fork (×5), right sections (×1 explicit, many swaps),
exponent notation for big constants (×1).

## v17: near and in (Day 9)

Day 9 deduces damaged pipe shapes on a 140×140 grid from their neighbours until nothing
changes: local constraint propagation, the grid version of a cellular automaton.
- New *`near`* 🏘️: every cell's four neighbours (up, right, down, left) as a grid of lists,
  with a fill value outside the grid (dyadic) or without the missing ones (monadic). This
  covers flood fills, life-like automata and propagation, which recur on grid days.
- New *`in`* 🎟️: whole-value membership.
Stats: day 9 = 130 glyphs, 0.7 s (solver); reference 2.1 s.
The solver's own state (per direction: yes/no/unknown) beat my candidate-set reference.
Next candidates, by count: negative constants (×4), punctuation constants (×2), a lookup
table with default (×1), a per-cell grid modifier (×1), named values (×5, still open).

## v18: comps (Day 9 part 2)

Part 2 completes the board to one closed loop through every cell. Local deduction plus
one global rule settles it with no search: an undecided edge between two cells already on
the same path is off unless that path holds every cell. That rule needs connected
components.
- New *`comps`* 🔗: a map node → component number for a graph or any map of neighbour
  lists (links both ways). Regions, islands and loop checks recur on grid days.
- `turn` now pervades over its count too, so `0 1 2 3 turn` gives the four directions.
- Lesson recorded for the reference: apply a global rule to a state where every edge agrees
  on both sides; interleaving it with one-sided local updates produced contradictions.
Stats: day 9 = 286 glyphs, 2.3 s (solver); reference 4.2 s, part 1 rewritten to 0.8 s.
Next candidates: negative constants (×5), a grid of positions (×2), a debug/trace construct
(×2), named values / dyadic fork (×6), punctuation constants (×3).

## v19: lattice and assign (Day 10)

Day 10 sends robots through mazes to distinct shelters with the fewest total moves. Because
robots are interchangeable, it is shortest paths plus a minimum-cost matching.
- New *`lattice`* 🕸️: the graph of a grid's truthy cells (positions, 4-neighbour links), so
  `bfs`, `comps` and `at` work on any maze without building the graph by hand.
- New *`assign`* 🤝: minimum-cost assignment of rows to distinct columns (Hungarian method),
  exact and polynomial; tested against brute force on 40 random matrices.
Stats: day 10 = 64 glyphs, 7 ms (solver); reference 19 ms.
Next candidates: negative constants (×6), symbol/punctuation constants (×4), bfs as a map /
a distance matrix (×1), named values (×6).

## v20: trek (Day 10 part 2)

Part 2 broadcasts each move to every robot. Robots sit in separate mazes, so the task is the
shortest move sequence that leaves every automaton in its goal at once: a search over joint
states, up to 17¹² for the 12-robot region. Plain BFS ran out of memory; A* with the
largest single-robot maze distance as the bound expands at most 153k states.
- New 2-modifier *`trek`* 🦶: `n trek h`, the fewest steps from a state to one with h = 0,
  for any state values and any admissible bound (A*; with a 0/1 bound it is BFS). States
  that improve after expansion are re-opened, which a test with an inconsistent bound
  caught missing in the first version. Implicit-graph search is AoC's most common shape.
- `at` now says when its left argument is not a map, instead of leaking a Racket error.
- glyphs.rktd: comments that earlier inserts had piled onto one line are back on their own.
Stats: day 10 = 330 glyphs, 1.0 s (solver and reference alike).
Next candidates: negative constants (×6), a left-only `with` (×1), lookup with default (×2),
symbol constants (×4), named values (×7).

## v21: negative constants (Day 11)

Day 11 runs a tiny accumulator program with conditional add and subtract-from instructions:
a fold over the lines, choosing each instruction's effect with `by`. Nothing new was needed
for that, so this version takes the most requested gap (×6): negative number constants.
- New *minus sign* 🥶, written directly before digits (`🥶🍐` is -1); it works in list
  constants, spells as `-1`, and a sign with no digits after it is a lexer error. It is part of
  the number, not a function (`sub` still negates values).
- The spec now lists it in its own section.
Stats: day 11 = 85 glyphs, 1 ms.
Open, by count: named values / dyadic fork (×8), punctuation constants (×5), constant
functions (×2), pattern matching on text (×2).

## v22: spans (Day 11 part 2)

Part 2 asks how many starting values make the accumulator program end at 2026. Running
forwards on pieces of the number line blows up (every condition can split every piece);
running backwards from the set {2026} stays small (90,270 ranges at the end). The language had
no way to hold a large set of integers.
- New *`spans`* 🎿: sets of integers as lists of inclusive ranges (lo hi). Monadic: normal
  form (drop empty ranges, sort, merge overlapping or adjacent). Dyadic: intersection.
  Existing arithmetic pervades into ranges, so shifting is `add`, reflecting is `sub` then
  `sort each`, and size is `sum (1 add sub swap spread) each`. Ranges and interval sets are a
  recurring AoC shape. Tests compare against brute-force membership on 300 random sets;
  three mutants (no merge of adjacent ranges, a wrong advance in the intersection, keeping
  empty ranges) all fail, the last only after a structural check was added.
Stats: day 11 = 268 glyphs, 84 ms.
Next candidates: infinity or open-ended ranges, span difference and size (×1 each),
nested list constants (×2), named values / dyadic fork (×8), symbol literals (×6).

## v23: cheapest, sections with two arguments, more helper names (Day 12)

Day 12 builds a map by expanding a grid of room names recursively eight times (19¹⁰ cells across)
and asks for the shortest walk from the left edge to the right edge. It is solved level by level:
each room type gets a summary (shortest distances between its four middle doors, from its left
edge, and to its right edge), and the next level's summary comes from weighted shortest paths over
a grid of the level below. An independent checker agreed with brute-force BFS at every depth small
enough to build. The language had only unweighted search.
- New *`cheapest`* 📯: Dijkstra over a list of (from to weight) edges, from (node distance)
  starts, giving a map of least distances. Weighted shortest paths are among the most common AoC
  needs. Tested against Floyd–Warshall on random graphs; following edges backwards and never
  re-relaxing both fail (two other mutants, a max-heap and no stale check, are only slower, not wrong).
- *Sections called with two arguments* now keep their constant and ignore x (`5 left` is 5
  either way); before, they crashed, so no program changes meaning.
- *Ten more helper names* (slotM–slotV): the reference needed 22 helpers.
- *`paragraphs`* now treats several blank lines in a row as one separator (the solver hit the
  old behaviour, a leading newline in the next block, as an off-by-one).
Stats: day 12 = 255 glyphs, 290 ms (solver); the reference is 3.4 s.
Open at the end of the run: named values / a dyadic fork with many branches (×9), symbol
constants (×7), chunking, a pass-through debug print, all-pairs distances.
