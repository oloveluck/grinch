# The grinch language

This document is the complete definition of grinch. Programs are written only in the
emoji listed below; spaces and line breaks are layout. Any other character is an error.

## Programs

- A program is a file of lines. Blank lines are ignored.
- The first line that is not a helper definition is **part 1**, the second is **part 2**.
  Each is a function; it is called with the whole puzzle input as one string, and its
  result is printed.
- `💌` starts a comment: the rest of the line is ignored, whatever it contains.
- `NAME 🏷️ pipeline` on its own line defines a helper (see Helper names).

## Grammar and evaluation

```
line     := NAME IS pipeline | pipeline
pipeline := item item ...           composition, applied right to left
item     := constant? term          a constant fixes the term's LEFT argument
constant := value value ...         one number or text, or several (separated by spaces) = a list
term     := atom (M1 | M2 operand)*  modifiers apply left to right
operand  := atom M1* | OPEN … CLOSE | number   an unbracketed operand keeps its own 1-modifiers
atom     := function | NAME | OPEN pipeline CLOSE
```

1. **Pipelines.** `f g h` means f(g(h(x))): the rightmost function receives the argument(s),
   each one to its left receives the previous result. If a pipeline is called with two
   arguments, only its rightmost function gets both.
2. **Sections.** A constant before a term fixes the term's left argument: `3 f` means
   y ↦ (3 f y). It applies to the whole term including its modifiers: `0 f fold` is
   y ↦ (0 (f fold) y), a fold with initial value 0. Several numbers separated by spaces
   form one list constant: `1 2 3 f` means y ↦ ((1 2 3) f y). Called with two arguments x and
   y, a section ignores x and is still (3 f y); so `5 left` is the constant 5 either way. Text constants (below) work
   the same way. A one-item list is `box` of a constant; other characters come from `code`.
3. **Modifiers** bind tighter than pipelines and are applied left to right:
   `f M1 M2` is (f M1) M2. The right operand of a 2-modifier keeps its own 1-modifiers:
   `f A g M1` is f A (g M1). But a bracketed right operand is complete: `f A (g) M1` is
   (f A (g)) M1. To apply M1 to the whole `f A g`, either form works: `(f A g) M1`.
   To modify a whole pipeline, group it.
4. **Monadic vs dyadic.** Every function and modifier result accepts one or two
   arguments. One argument: the monadic meaning. Two (x, y): the dyadic meaning `x f y`.
5. **Pervasion.** Arithmetic and comparison functions reach into nested lists: list with
   list pairs items up, stopping at the end of the shorter list; list with a single value
   applies it to each item. So `x f y` on two grids works on their overlap from the top-left.
   To apply f to every item of a list x with the same whole y, use `f across`.

## Values

Exact integers (unbounded), characters, strings, grid positions, and lists of values (nested
freely). A **grid** is a list of rows. A **position** in a grid is one value, the Gaussian
integer r + c·i for row r (counting down from 0) and column c (counting right from 0):
`add` moves it, `sub` gives the displacement between two positions, `mul` scales it, and
`turn` rotates it. Positions are compared and found as whole values. There are
no booleans: comparisons return 1 or 0. Truthy means anything except 0, the empty list and
the empty string. `eq`, `ne` and `match` compare values of any kind (a character never
equals a number); `lt` and `gt` need two numbers, two characters or two strings.
The sum of an empty list is 0 and its product is 1.

Brackets: `🌛` opens a group and `🌜` closes it.

**Text constants.** Regional-indicator letters 🇦 … 🇿 stand for the capital letters A … Z.
Directly adjacent letters form one text constant: 🇳🇴🇪🇱 is the text "NOEL" (a string, equal to
the same word read from the input). A text constant is used like a number constant: before a
function it fixes the left argument, and constants separated by spaces form a list.

**Branches.** Inside a group, `🎋` separates branches: `🌛 f 🎋 g 🎋 h 🌜` is one function.
Called with one argument y it returns the list of every branch applied to y, so
`F 🪅 🌛 g 🎋 h 🌜` is the fork F(g y, h y). Called as `x (…) y` it applies branch number x
(counting from 0) to y alone, and the other branches are not run: this is how a program
chooses between behaviours, for example by a number computed from the data. Each branch
is a full pipeline.

## Functions

Called with one argument y (monadic, written `f y`) or two arguments x and y (dyadic, written `x f y`). Each entry gives the meanings that exist; using a missing one is an error.

| emoji | name | meaning |
|---|---|---|
| 📜 | lines | monadic: text → list of lines (trailing newline ignored); on a list, applies to each item |
| ✉️ | paragraphs | monadic: text → list of blocks separated by one or more blank lines (several blank lines in a row are one separator) |
| 🍬 | ints | monadic: text → list of every integer in it (a leading - is kept); on a list, applies to each item |
| ✨ | chars | monadic: text → list of characters (trailing newline ignored) |
| 🍫 | grid | monadic: text → list of rows, each a list of characters |
| 🎶 | words | monadic: text → list of whitespace-separated words |
| 📮 | code | monadic: a character → its Unicode code point; a number → the character with that code point; a string → list of code points. Applies to every item of a list |
| 🎅 | add | dyadic: x+y. monadic: y unchanged |
| 💚 | sub | dyadic: x-y. monadic: -y |
| 🎄 | mul | dyadic: x×y. monadic: sign of y (-1, 0 or 1) |
| 🥧 | div | dyadic: floor(x÷y). monadic: floor(1÷y). For positions the quotient is exact and each part is floored, so it divides one position by another |
| 🍗 | mod | dyadic: y modulo x (so a section `3 mod` is "mod 3"). monadic: absolute value of y |
| 🧝 | min | dyadic: the smaller of x and y. monadic: smallest item of the list y (a single number: itself) |
| 🏔️ | max | dyadic: the larger of x and y. monadic: largest item of the list y (a single number: itself) |
| 🧤 | eq | dyadic: 1 if x=y else 0, item by item |
| 🧦 | ne | dyadic: 1 if x≠y else 0, item by item |
| 🛷 | lt | dyadic: 1 if x<y else 0, item by item (numbers, chars, strings) |
| 🌠 | gt | dyadic: 1 if x>y else 0, item by item |
| 🥂 | match | dyadic: 1 if x and y are entirely equal values else 0 (not item by item) |
| 🛍️ | sum | monadic: sum of a list (0 if empty; a single number is its own sum) |
| 🎆 | product | monadic: product of a list (1 if empty; a single number is its own product) |
| 🧣 | length | monadic: number of items in a list, or of characters in a text |
| 🦌 | reverse | monadic: the list reversed |
| 🧸 | sort | monadic: list sorted ascending (lists compare item by item). dyadic: y reordered by sorting the keys x ascending. Both are stable: equal keys keep their original order |
| 🧥 | zip | monadic: transpose a list of rows into a list of columns. dyadic: list of pairs (x_i y_i), as long as the shorter list |
| 🏠 | windows | monadic: list of adjacent pairs. dyadic: every run of x consecutive items of y |
| 🔔 | pick | monadic: first item. dyadic: item x of y, counting from 0 (negative counts from the end); x may be a list of indices. On a text y the items are its characters, and a list of indices gives a text |
| 🥛 | take | monadic: first item. dyadic: the first x items of y (negative x: the last -x); the whole list if it is shorter |
| 🪵 | drop | monadic: all but the first item. dyadic: y without its first x items (negative x: without the last -x); the empty list if it is shorter |
| 🕯️ | count | monadic: how many times each distinct item occurs, as a list in the same order as `unique y` (item i of `count y` is the count of item i of `unique y`). dyadic: how many times x occurs in y (x may be a list) |
| ⭐ | unique | monadic: list without duplicates, first occurrences kept. dyadic: 1 if x is an item of y else 0 |
| 🚂 | range | monadic: 0,1,…,y-1. dyadic: x,…,y inclusive (counts down if x>y) |
| 🧶 | concat | monadic: join a list of lists into one list; a list of characters and strings joins into one string. dyadic: x followed by y (single values are treated as one-item lists; two strings join) |
| 🏘️ | near | dyadic: x near g, for a grid g (a list of rows): a grid of the same shape whose every cell is the list of that cell's 4 neighbours in the order up, right, down, left; a neighbour outside the grid is x. monadic: the same, but neighbours outside the grid are left out (so border cells have 2 or 3) |
| 🎟️ | in | dyadic: 1 if x is an item of the list y (or a character of the text y), else 0. The whole x is looked for: a list x is one item, not several |
| 🌟 | find | dyadic: the index (from 0) of y in the list x, or the length of x if y is absent; if y is a list, done for each item. monadic: the indices of the truthy items of the list y; if y is a grid (a list of lists), the positions r + c·i of its truthy cells, row by row |
| 🧭 | turn | monadic: a position (see Values) turned a quarter turn clockwise on screen: r + c·i becomes c − r·i (multiplication by −i); applies to every item of a list. dyadic: turned x quarter turns; x may be a list (one result per count), so `0 1 2 3 turn` of a position gives its four rotations |
| 🗺️ | parts | monadic: a position r + c·i → the pair (r c); applies to every item of a list. dyadic: the position x + y·i (row x, column y) |
| ⛪ | group | dyadic: the items of y collected by key: x and y have the same length, and the result has one list per distinct key of x, in the order `unique x` gives (so it lines up with `unique x` and `count x`). monadic: y group y (equal items together) |
| 🔢 | digits | dyadic: the base-x digits of the natural number y, most significant first (0 gives the list 0). monadic: base 10. On a list, applies to each item |
| 🧮 | undigits | dyadic: the number whose base-x digits are the list y (the empty list gives 0). monadic: base 10 |
| 🔁 | replace | dyadic: x is a pair (old new); the list y with every occurrence of old replaced by new, left to right, without overlaps. old and new are single items, or lists meaning runs of consecutive items |
| 💡 | graph | monadic: a list of rows (node n1 n2 …) → an undirected graph in which node is linked to each n_k; a two-item row is one edge; rows may repeat a node. dyadic: x truthy makes the links directed (node → n_k only). A graph is a map from each node to its sorted neighbours; it is one value, not a list |
| 🪩 | nodes | monadic: the keys of the map y (the nodes of a graph), sorted. Per-node results (bfs, monadic at) are aligned with this list |
| 🧵 | at | dyadic: the value at key y in the map x, or the empty list if y is not a key (for a graph: the sorted neighbours of node y); if y is a list of keys, a list of values. monadic: the value at every key of the map y, aligned with nodes |
| 🧾 | dict | monadic: a list of (key value) pairs → a map; a later pair replaces an earlier one with the same key. dyadic: the map from keys x to values y. A map is one value, not a list; keys may be any values (numbers, text, positions, lists) |
| 🕸️ | lattice | monadic: the graph of the truthy cells of the grid y (a list of rows): its nodes are their positions r + c·i, each linked to the truthy cells directly above, below, left and right of it. Use it with bfs, comps and at |
| 🤝 | assign | monadic: y is a cost matrix (a list of rows of numbers); the least possible total cost of matching each row to a different column (with more rows than columns: each column to a different row). Solved exactly (Hungarian method), fast for hundreds of rows |
| 🔗 | comps | monadic: the connected components of the graph y (or of any map whose values are lists of keys, such as one built with dict), links taken both ways: a map from every node to its component's number, components numbered 0, 1, … in the order their first node appears among the sorted nodes. Nodes that only appear as neighbours are included |
| 🐾 | bfs | dyadic: breadth-first search in the graph x from node y (or, if y is a list, from whichever of those nodes is nearest): the number of steps to every node, aligned with nodes x, with -1 for unreachable nodes |
| 🪞 | flip | monadic: mirror a position: r + c·i → r − c·i (with turn, every rotation and reflection of a grid). On a list, applies to each item |
| 🧩 | solve | monadic: y is a list of linear equations, each a list (vars coefs const) meaning coef_1·var_1 + coef_2·var_2 + … = const (a variable may appear more than once). Solves them exactly and returns a map from every variable the equations determine to its value; variables they leave free are not in the map. Constants may be numbers or positions, so one call solves both coordinates. Contradictory equations are an error |
| 📯 | cheapest | dyadic: shortest paths with weights (Dijkstra). x is a list of edges, each a triple (from to weight): directed, weight >= 0, nodes any values; y is a list of starting (node distance) pairs. The result is a map from every node reachable from a start to its least total distance (start distance plus edge weights); look distances up with at. Running several searches over the same edge list is cheap |
| 🎿 | spans | sets of integers written as lists of inclusive ranges (lo hi). monadic: the set y in normal form: empty ranges (lo > hi) dropped, the rest sorted and overlapping or adjacent ranges merged, e.g. ((5 9) (1 2) (3 3) (8 12) (7 6)) gives ((1 3) (5 12)). dyadic: the intersection of the sets x and y, in normal form. Arithmetic pervades into ranges, so `3 add` shifts a set; `sub` from a number reflects each range, which reverses it: sort each range first |
| 🧺 | box | monadic: a list with y as its only item, (y). dyadic: the pair (x y) |
| 👼 | id | monadic: y. dyadic: y (the right argument) |
| 🧑‍🎄 | left | monadic: y. dyadic: x (the left argument) |

## 1-modifiers

Postfix: written after the function they modify, `f M`. The result is a function.

| emoji | name | meaning |
|---|---|---|
| 🎁 | each | f each: monadic: f applied to every item of y. dyadic: f(x_i, y_i) item by item, as long as the shorter list; if one side is not a list it is used for every item of the other |
| 🔭 | bisect | p bisect: monadic: the least integer n ≥ y for which p(n) is true, found by binary search (about 2·log₂ n calls of p, so n may be astronomically large). p must be monotone: false for every n below the answer and true from it on. dyadic: x is passed along, testing p(x, n). If p is never true it does not stop |
| 🔦 | seek | f seek: monadic: the first item y_i of the list y for which f(y_i) is true (not 0), or the empty list if there is none. dyadic: the first y_i for which f(x, y_i) is true. It stops at the first match, so later items are never computed with |
| 🎠 | across | f across: dyadic: the list of f(x_i, y) for every item x_i of the list x, with the whole of y each time. monadic: f applied to every item of y (like each) |
| 🎀 | fold | f fold: monadic: left fold of list y, starting from its first item: f(f(y0,y1),y2)…. dyadic: the same starting from x: f(f(x,y0),y1)… |
| 📦 | scan | f scan: like fold but returns the list of every intermediate result (monadic includes y0; dyadic excludes x) |
| 🍽️ | table | f table: dyadic: list of rows, row i = f(x_i, y_j) for every j. monadic: y table y |
| ☃️ | fixpoint | f fixpoint: monadic: apply f to y repeatedly until the result stops changing. dyadic: the same with g(v)=f(x,v) |
| 🤶 | swap | f swap: dyadic: f(y, x). monadic: f(y, y) |
| 🪅 | spread | f spread: monadic: call f with the items of list y as its arguments (a pair (a b) gives f(a, b)). dyadic: f(x, items of y…) |
| 😇 | keep | f keep: monadic: the items v of list y for which f(v) is truthy. dyadic: the items v for which f(x, v) is truthy |

## 2-modifiers

Infix: `f M g`. The right operand is one function or a number. The result is a function.

| emoji | name | meaning |
|---|---|---|
| 🌨️ | over | f over g: monadic: f(g(y)). dyadic: f(g(x), g(y)) |
| 🥨 | also | f also g: monadic: the pair (f(y) g(y)). dyadic: the pair (f(x,y) g(x,y)) |
| 🦶 | trek | n trek h: monadic: the fewest steps from the state y to a state s with h(s) = 0, where n(s) is the list of states one step from s (a state is any value: a number, position, list…) and h(s) is a lower bound on the steps still needed: it must never be more than the true number, and must be 0 exactly at the goal states. A* search; with h = 1 for non-goals and 0 for goals it is plain breadth-first search, and a better bound only makes it faster. -1 if no goal can be reached. dyadic: x is passed to both, n(x, s) and h(x, s) |
| ⏳ | until | f until p: monadic: apply f to y again and again until p(value) is true, and return that value; p is tested before every step, so y itself is returned if p(y) holds. dyadic: x is passed along: the step is w ↦ f(x, w) and the test is p(x, w). This is the language's general loop: keep the loop's state in a list |
| 🪄 | by | F by p, where F is a group with branches ( f alt g alt … ): monadic: the branch numbered p(y), counting from 0, applied to y. dyadic: the branch numbered p(x, y) applied to x and y (so the chosen branch sees both arguments). Only the chosen branch runs |
| 🍭 | with | f with g: dyadic: x f (x g y), so x is given to both. monadic: y f (g y) |
| 🔥 | power | f power n: monadic: f applied n times to y. dyadic: g(v)=f(x,v) applied n times to y. n may be a function of the argument(s) |

## Digits

Adjacent digit glyphs (no space between) form one decimal number. A space separates two numbers.

| emoji | name | meaning |
|---|---|---|
| ❄️ | digit0 | the digit 0 |
| 🍐 | digit1 | the digit 1 |
| 🕊️ | digit2 | the digit 2 |
| 🐔 | digit3 | the digit 3 |
| 🐦‍⬛ | digit4 | the digit 4 |
| 💍 | digit5 | the digit 5 |
| 🪿 | digit6 | the digit 6 |
| 🦢 | digit7 | the digit 7 |
| 🐄 | digit8 | the digit 8 |
| 💃 | digit9 | the digit 9 |

## Negative numbers

The minus sign is written directly before a number's digits, with no space, and makes that number negative. It works inside list constants too. It is part of the number: to negate a computed value, use the function sub.

| emoji | name | meaning |
|---|---|---|
| 🥶 | minus | written directly before digits (no space), makes the number negative: minus 1 2 is -12. It is part of the number, not a function |

## Helper names

Name a helper function: a line `NAME IS <pipeline>`. Use NAME like any function, on any line (before or after its definition).

| emoji | name | meaning |
|---|---|---|
| 🐧 | slotA | a name for a helper defined with `is` |
| 🐻‍❄️ | slotB | a name for a helper defined with `is` |
| 🦭 | slotC | a name for a helper defined with `is` |
| 🦊 | slotD | a name for a helper defined with `is` |
| 🦉 | slotE | a name for a helper defined with `is` |
| 🐿️ | slotF | a name for a helper defined with `is` |
| 🦃 | slotG | a name for a helper defined with `is` |
| 🐑 | slotH | a name for a helper defined with `is` |
| 🐇 | slotI | a name for a helper defined with `is` |
| 🦔 | slotJ | a name for a helper defined with `is` |
| 🐈 | slotK | a name for a helper defined with `is` |
| 🐕 | slotL | a name for a helper defined with `is` |
| 🦙 | slotM | a name for a helper defined with `is` |
| 🐐 | slotN | a name for a helper defined with `is` |
| 🐂 | slotO | a name for a helper defined with `is` |
| 🐎 | slotP | a name for a helper defined with `is` |
| 🦝 | slotQ | a name for a helper defined with `is` |
| 🦡 | slotR | a name for a helper defined with `is` |
| 🦫 | slotS | a name for a helper defined with `is` |
| 🐓 | slotT | a name for a helper defined with `is` |
| 🦚 | slotU | a name for a helper defined with `is` |
| 🦜 | slotV | a name for a helper defined with `is` |

Names in the tables are for explanation only; programs contain the emoji.

## Worked example

Input: two columns of integers. Part 1: sort each column, pair them up, sum the absolute
differences. Part 2: sum of each left number times how often it occurs in the right column.

```
🛍️🍗💚🪅🎁🧥🧸🎁🧥🍬📜
🛍️🎄🪅🔔🥨🌛🕯️🪅🌜🧥🍬📜
```

Read right to left, part 1 is: lines → ints of each line → zip (transpose into two columns)
→ sort each column → zip (pair them back up) → subtract within each pair (sub spread, each)
→ absolute value (monadic mod) → sum.

## Running a program

You are given a command that runs your program on an input file and prints each part.
Errors in reading a program give the line and column of the offending glyph. Errors while
running name the construct (emoji and name) in which they happened, innermost first; an
error in one part is printed as that part's result and does not stop the other part.
