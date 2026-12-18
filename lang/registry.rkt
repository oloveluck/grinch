#lang racket/base
;; The abstract syntax of grinch: every construct's name, role and meaning.
;; Emojis are bound to these names in glyphs.rktd (the owner's file).
;;
;; Roles drive parsing:
;;   fn     function, monadic `f x` or dyadic `x f y`
;;   mod1   postfix modifier on a function: `f each`
;;   mod2   infix modifier between operands: `f over g`
;;   digit  numeral glyph; adjacent digits form one number
;;   minus  sign glyph directly before digits: a negative number (v21)
;;   slot   name for a helper function defined on its own line
;;   open close is note   structure (grouping, definition, comment)
(require racket/match)
(provide registry entry entry-name entry-role entry-doc
         role-of known-name? runtime-id digit-value)

(struct entry (name role doc) #:transparent)

(define (fns . specs) (for/list ([s specs]) (entry (car s) 'fn (cadr s))))

(define registry
  (append
   ;; parsing
   (fns '(lines "monadic: text → list of lines (trailing newline ignored); on a list, applies to each item")
        '(paragraphs "monadic: text → list of blocks separated by one or more blank lines (several blank lines in a row are one separator)")
        '(ints "monadic: text → list of every integer in it (a leading - is kept); on a list, applies to each item")
        '(chars "monadic: text → list of characters (trailing newline ignored)")
        '(grid "monadic: text → list of rows, each a list of characters")
        '(words "monadic: text → list of whitespace-separated words")
        '(code "monadic: a character → its Unicode code point; a number → the character with that code point; a string → list of code points. Applies to every item of a list"))
   ;; arithmetic and comparison
   (fns '(add "dyadic: x+y. monadic: y unchanged")
        '(sub "dyadic: x-y. monadic: -y")
        '(mul "dyadic: x×y. monadic: sign of y (-1, 0 or 1)")
        '(div "dyadic: floor(x÷y). monadic: floor(1÷y). For positions the quotient is exact and each part is floored, so it divides one position by another")
        '(mod "dyadic: y modulo x (so a section `3 mod` is \"mod 3\"). monadic: absolute value of y")
        '(min "dyadic: the smaller of x and y. monadic: smallest item of the list y (a single number: itself)")
        '(max "dyadic: the larger of x and y. monadic: largest item of the list y (a single number: itself)")
        '(eq "dyadic: 1 if x=y else 0, item by item")
        '(ne "dyadic: 1 if x≠y else 0, item by item")
        '(lt "dyadic: 1 if x<y else 0, item by item (numbers, chars, strings)")
        '(gt "dyadic: 1 if x>y else 0, item by item")
        '(match "dyadic: 1 if x and y are entirely equal values else 0 (not item by item)"))
   ;; lists
   (fns '(sum "monadic: sum of a list (0 if empty; a single number is its own sum)")
        '(product "monadic: product of a list (1 if empty; a single number is its own product)")
        '(length "monadic: number of items in a list, or of characters in a text")
        '(reverse "monadic: the list reversed")
        '(sort "monadic: list sorted ascending (lists compare item by item). dyadic: y reordered by sorting the keys x ascending. Both are stable: equal keys keep their original order")
        '(zip "monadic: transpose a list of rows into a list of columns. dyadic: list of pairs (x_i y_i), as long as the shorter list")
        '(windows "monadic: list of adjacent pairs. dyadic: every run of x consecutive items of y")
        '(pick "monadic: first item. dyadic: item x of y, counting from 0 (negative counts from the end); x may be a list of indices. On a text y the items are its characters, and a list of indices gives a text")
        '(take "monadic: first item. dyadic: the first x items of y (negative x: the last -x); the whole list if it is shorter")
        '(drop "monadic: all but the first item. dyadic: y without its first x items (negative x: without the last -x); the empty list if it is shorter")
        '(count "monadic: how many times each distinct item occurs, as a list in the same order as `unique y` (item i of `count y` is the count of item i of `unique y`). dyadic: how many times x occurs in y (x may be a list)")
        '(unique "monadic: list without duplicates, first occurrences kept. dyadic: 1 if x is an item of y else 0")
        '(range "monadic: 0,1,…,y-1. dyadic: x,…,y inclusive (counts down if x>y)")
        '(concat "monadic: join a list of lists into one list; a list of characters and strings joins into one string. dyadic: x followed by y (single values are treated as one-item lists; two strings join)")
        '(near "dyadic: x near g, for a grid g (a list of rows): a grid of the same shape whose every cell is the list of that cell's 4 neighbours in the order up, right, down, left; a neighbour outside the grid is x. monadic: the same, but neighbours outside the grid are left out (so border cells have 2 or 3)")
        '(in "dyadic: 1 if x is an item of the list y (or a character of the text y), else 0. The whole x is looked for: a list x is one item, not several")
        '(find "dyadic: the index (from 0) of y in the list x, or the length of x if y is absent; if y is a list, done for each item. monadic: the indices of the truthy items of the list y; if y is a grid (a list of lists), the positions r + c·i of its truthy cells, row by row")
        '(turn "monadic: a position (see Values) turned a quarter turn clockwise on screen: r + c·i becomes c − r·i (multiplication by −i); applies to every item of a list. dyadic: turned x quarter turns; x may be a list (one result per count), so `0 1 2 3 turn` of a position gives its four rotations")
        '(parts "monadic: a position r + c·i → the pair (r c); applies to every item of a list. dyadic: the position x + y·i (row x, column y)")
        '(group "dyadic: the items of y collected by key: x and y have the same length, and the result has one list per distinct key of x, in the order `unique x` gives (so it lines up with `unique x` and `count x`). monadic: y group y (equal items together)")
        '(digits "dyadic: the base-x digits of the natural number y, most significant first (0 gives the list 0). monadic: base 10. On a list, applies to each item")
        '(undigits "dyadic: the number whose base-x digits are the list y (the empty list gives 0). monadic: base 10")
        '(replace "dyadic: x is a pair (old new); the list y with every occurrence of old replaced by new, left to right, without overlaps. old and new are single items, or lists meaning runs of consecutive items")
        '(graph "monadic: a list of rows (node n1 n2 …) → an undirected graph in which node is linked to each n_k; a two-item row is one edge; rows may repeat a node. dyadic: x truthy makes the links directed (node → n_k only). A graph is a map from each node to its sorted neighbours; it is one value, not a list")
        '(nodes "monadic: the keys of the map y (the nodes of a graph), sorted. Per-node results (bfs, monadic at) are aligned with this list")
        '(at "dyadic: the value at key y in the map x, or the empty list if y is not a key (for a graph: the sorted neighbours of node y); if y is a list of keys, a list of values. monadic: the value at every key of the map y, aligned with nodes")
        '(dict "monadic: a list of (key value) pairs → a map; a later pair replaces an earlier one with the same key. dyadic: the map from keys x to values y. A map is one value, not a list; keys may be any values (numbers, text, positions, lists)")
        '(lattice "monadic: the graph of the truthy cells of the grid y (a list of rows): its nodes are their positions r + c·i, each linked to the truthy cells directly above, below, left and right of it. Use it with bfs, comps and at")
        '(assign "monadic: y is a cost matrix (a list of rows of numbers); the least possible total cost of matching each row to a different column (with more rows than columns: each column to a different row). Solved exactly (Hungarian method), fast for hundreds of rows")
        '(comps "monadic: the connected components of the graph y (or of any map whose values are lists of keys, such as one built with dict), links taken both ways: a map from every node to its component's number, components numbered 0, 1, … in the order their first node appears among the sorted nodes. Nodes that only appear as neighbours are included")
        '(bfs "dyadic: breadth-first search in the graph x from node y (or, if y is a list, from whichever of those nodes is nearest): the number of steps to every node, aligned with nodes x, with -1 for unreachable nodes")
        '(flip "monadic: mirror a position: r + c·i → r − c·i (with turn, every rotation and reflection of a grid). On a list, applies to each item")
        '(solve "monadic: y is a list of linear equations, each a list (vars coefs const) meaning coef_1·var_1 + coef_2·var_2 + … = const (a variable may appear more than once). Solves them exactly and returns a map from every variable the equations determine to its value; variables they leave free are not in the map. Constants may be numbers or positions, so one call solves both coordinates. Contradictory equations are an error")
        '(cheapest "dyadic: shortest paths with weights (Dijkstra). x is a list of edges, each a triple (from to weight): directed, weight >= 0, nodes any values; y is a list of starting (node distance) pairs. The result is a map from every node reachable from a start to its least total distance (start distance plus edge weights); look distances up with at. Running several searches over the same edge list is cheap")
        '(spans "sets of integers written as lists of inclusive ranges (lo hi). monadic: the set y in normal form: empty ranges (lo > hi) dropped, the rest sorted and overlapping or adjacent ranges merged, e.g. ((5 9) (1 2) (3 3) (8 12) (7 6)) gives ((1 3) (5 12)). dyadic: the intersection of the sets x and y, in normal form. Arithmetic pervades into ranges, so `3 add` shifts a set; `sub` from a number reflects each range, which reverses it: sort each range first")
        '(box "monadic: a list with y as its only item, (y). dyadic: the pair (x y)")
        '(id "monadic: y. dyadic: y (the right argument)")
        '(left "monadic: y. dyadic: x (the left argument)"))
   ;; modifiers
   (list (entry 'each 'mod1 "f each: monadic: f applied to every item of y. dyadic: f(x_i, y_i) item by item, as long as the shorter list; if one side is not a list it is used for every item of the other")
         (entry 'bisect 'mod1 "p bisect: monadic: the least integer n ≥ y for which p(n) is true, found by binary search (about 2·log₂ n calls of p, so n may be astronomically large). p must be monotone: false for every n below the answer and true from it on. dyadic: x is passed along, testing p(x, n). If p is never true it does not stop")
  (entry 'seek 'mod1 "f seek: monadic: the first item y_i of the list y for which f(y_i) is true (not 0), or the empty list if there is none. dyadic: the first y_i for which f(x, y_i) is true. It stops at the first match, so later items are never computed with")
         (entry 'across 'mod1 "f across: dyadic: the list of f(x_i, y) for every item x_i of the list x, with the whole of y each time. monadic: f applied to every item of y (like each)")
         (entry 'fold 'mod1 "f fold: monadic: left fold of list y, starting from its first item: f(f(y0,y1),y2)…. dyadic: the same starting from x: f(f(x,y0),y1)…")
         (entry 'scan 'mod1 "f scan: like fold but returns the list of every intermediate result (monadic includes y0; dyadic excludes x)")
         (entry 'table 'mod1 "f table: dyadic: list of rows, row i = f(x_i, y_j) for every j. monadic: y table y")
         (entry 'fixpoint 'mod1 "f fixpoint: monadic: apply f to y repeatedly until the result stops changing. dyadic: the same with g(v)=f(x,v)")
         (entry 'swap 'mod1 "f swap: dyadic: f(y, x). monadic: f(y, y)")
         (entry 'spread 'mod1 "f spread: monadic: call f with the items of list y as its arguments (a pair (a b) gives f(a, b)). dyadic: f(x, items of y…)")
         (entry 'keep 'mod1 "f keep: monadic: the items v of list y for which f(v) is truthy. dyadic: the items v for which f(x, v) is truthy")
         (entry 'over 'mod2 "f over g: monadic: f(g(y)). dyadic: f(g(x), g(y))")
         (entry 'also 'mod2 "f also g: monadic: the pair (f(y) g(y)). dyadic: the pair (f(x,y) g(x,y))")
         (entry 'trek 'mod2 "n trek h: monadic: the fewest steps from the state y to a state s with h(s) = 0, where n(s) is the list of states one step from s (a state is any value: a number, position, list…) and h(s) is a lower bound on the steps still needed: it must never be more than the true number, and must be 0 exactly at the goal states. A* search; with h = 1 for non-goals and 0 for goals it is plain breadth-first search, and a better bound only makes it faster. -1 if no goal can be reached. dyadic: x is passed to both, n(x, s) and h(x, s)")
         (entry 'until 'mod2 "f until p: monadic: apply f to y again and again until p(value) is true, and return that value; p is tested before every step, so y itself is returned if p(y) holds. dyadic: x is passed along: the step is w ↦ f(x, w) and the test is p(x, w). This is the language's general loop: keep the loop's state in a list")
         (entry 'by 'mod2 "F by p, where F is a group with branches ( f alt g alt … ): monadic: the branch numbered p(y), counting from 0, applied to y. dyadic: the branch numbered p(x, y) applied to x and y (so the chosen branch sees both arguments). Only the chosen branch runs")
         (entry 'with 'mod2 "f with g: dyadic: x f (x g y), so x is given to both. monadic: y f (g y)")
         (entry 'power 'mod2 "f power n: monadic: f applied n times to y. dyadic: g(v)=f(x,v) applied n times to y. n may be a function of the argument(s)"))
   ;; numerals
   (for/list ([d 10]) (entry (string->symbol (format "digit~a" d)) 'digit (format "the digit ~a" d)))
   ;; helper-function names
   (for/list ([s '(slotA slotB slotC slotD slotE slotF slotG slotH slotI slotJ slotK slotL slotM slotN slotO slotP slotQ slotR slotS slotT slotU slotV)])
     (entry s 'slot "a name for a helper defined with `is`"))
   ;; structure
   (list (entry 'minus 'minus "written directly before digits (no space), makes the number negative: minus 1 2 is -12. It is part of the number, not a function")
         (entry 'open  'open  "start a group")
         (entry 'alt   'alt   "inside a group, separates branches: ( f alt g alt h ). monadic: the list of every branch applied to y (so `F spread ( g alt h )` is a fork: F(g y, h y)). dyadic: branch number x, counting from 0, applied to y alone; the other branches are not run")
         (entry 'close 'close "end a group")
         (entry 'is    'is    "slot is …: define a helper on its own line")
         (entry 'note  'note  "comment: ignore the rest of the line"))))

(define by-name (for/hasheq ([e registry]) (values (entry-name e) e)))

;; role-of : Symbol -> (U Symbol #f)
(define (role-of name) (cond [(hash-ref by-name name #f) => entry-role] [else #f]))
(define (known-name? name) (hash-has-key? by-name name))

;; runtime-id : Symbol -> Symbol   (fn/mod name → identifier in runtime.rkt)
(define (runtime-id name) (string->symbol (format "g:~a" name)))

;; digit-value : Symbol -> Natural
(define (digit-value name)
  (match (symbol->string name)
    [(regexp #px"^digit(\\d)$" (list _ d)) (string->number d)]))
