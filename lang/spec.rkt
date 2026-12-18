#lang racket/base
;; Generates SPEC.md: the complete rules of grinch, and the ONLY thing a solver
;; agent sees about the language. Built from the registry and glyphs.rktd, so it
;; cannot drift from the implementation.
(require racket/string racket/list racket/format "registry.rkt" "lexer.rkt" "spell.rkt")
(provide spec-markdown)

(define role-titles
  '((fn    "Functions" "Called with one argument y (monadic, written `f y`) or two arguments x and y (dyadic, written `x f y`). Each entry gives the meanings that exist; using a missing one is an error.")
    (mod1  "1-modifiers" "Postfix: written after the function they modify, `f M`. The result is a function.")
    (mod2  "2-modifiers" "Infix: `f M g`. The right operand is one function or a number. The result is a function.")
    (digit "Digits" "Adjacent digit glyphs (no space between) form one decimal number. A space separates two numbers.")
    (minus "Negative numbers" "The minus sign is written directly before a number's digits, with no space, and makes that number negative. It works inside list constants too. It is part of the number: to negate a computed value, use the function sub.")
    (slot  "Helper names" "Name a helper function: a line `NAME IS <pipeline>`. Use NAME like any function, on any line (before or after its definition).")
    (open  "Structure" "")
    (close #f #f) (is #f #f) (note #f #f) (alt #f #f)))

(define (glyph-of pairs)
  (define h (for/hasheq ([p pairs]) (values (cadr p) (car p))))
  (λ (name) (hash-ref h name #f)))

(define (cell s) (string-replace s "|" "\\|"))

;; spec-markdown : -> String
(define (spec-markdown [pairs (load-glyphs)])
  (define g (glyph-of pairs))
  (define (show name) (or (g name) (format "(no emoji: ~a)" name)))
  (define (emoji-of-spelled s)
    (with-handlers ([exn:fail? (λ (e) #f)]) (unspell s pairs)))
  (define example-spelled
    "sum mod sub spread each zip sort each zip ints lines\nsum mul spread pick also ( count spread ) zip ints lines")
  (define example-emoji (emoji-of-spelled example-spelled))
  (string-append
   "# The grinch language\n\n"
   "This document is the complete definition of grinch. Programs are written only in the\n"
   "emoji listed below; spaces and line breaks are layout. Any other character is an error.\n\n"
   "## Programs\n\n"
   "- A program is a file of lines. Blank lines are ignored.\n"
   "- The first line that is not a helper definition is **part 1**, the second is **part 2**.\n"
   "  Each is a function; it is called with the whole puzzle input as one string, and its\n"
   "  result is printed.\n"
   (format "- `~a` starts a comment: the rest of the line is ignored, whatever it contains.\n" (show 'note))
   (format "- `NAME ~a pipeline` on its own line defines a helper (see Helper names).\n\n" (show 'is))
   "## Grammar and evaluation\n\n"
   "```\n"
   "line     := NAME IS pipeline | pipeline\n"
   "pipeline := item item ...           composition, applied right to left\n"
   "item     := constant? term          a constant fixes the term's LEFT argument\n"
   "constant := value value ...         one number or text, or several (separated by spaces) = a list\n"
   "term     := atom (M1 | M2 operand)*  modifiers apply left to right\n"
   "operand  := atom M1* | OPEN … CLOSE | number   an unbracketed operand keeps its own 1-modifiers\n"
   "atom     := function | NAME | OPEN pipeline CLOSE\n"
   "```\n\n"
   "1. **Pipelines.** `f g h` means f(g(h(x))): the rightmost function receives the argument(s),\n"
   "   each one to its left receives the previous result. If a pipeline is called with two\n"
   "   arguments, only its rightmost function gets both.\n"
   "2. **Sections.** A constant before a term fixes the term's left argument: `3 f` means\n"
   "   y ↦ (3 f y). It applies to the whole term including its modifiers: `0 f fold` is\n"
   "   y ↦ (0 (f fold) y), a fold with initial value 0. Several numbers separated by spaces\n"
   "   form one list constant: `1 2 3 f` means y ↦ ((1 2 3) f y). Called with two arguments x and
   y, a section ignores x and is still (3 f y); so `5 left` is the constant 5 either way. Text constants (below) work\n"
   "   the same way. A one-item list is `box` of a constant; other characters come from `code`.\n"
   "3. **Modifiers** bind tighter than pipelines and are applied left to right:\n"
   "   `f M1 M2` is (f M1) M2. The right operand of a 2-modifier keeps its own 1-modifiers:\n"
   "   `f A g M1` is f A (g M1). But a bracketed right operand is complete: `f A (g) M1` is\n"
   "   (f A (g)) M1. To apply M1 to the whole `f A g`, either form works: `(f A g) M1`.\n"
   "   To modify a whole pipeline, group it.\n"
   "4. **Monadic vs dyadic.** Every function and modifier result accepts one or two\n"
   "   arguments. One argument: the monadic meaning. Two (x, y): the dyadic meaning `x f y`.\n"
   "5. **Pervasion.** Arithmetic and comparison functions reach into nested lists: list with\n"
   "   list pairs items up, stopping at the end of the shorter list; list with a single value\n"
   "   applies it to each item. So `x f y` on two grids works on their overlap from the top-left.\n"
   "   To apply f to every item of a list x with the same whole y, use `f across`.\n\n"
   "## Values\n\n"
   "Exact integers (unbounded), characters, strings, grid positions, and lists of values (nested\n"
   "freely). A **grid** is a list of rows. A **position** in a grid is one value, the Gaussian\n"
   "integer r + c·i for row r (counting down from 0) and column c (counting right from 0):\n"
   "`add` moves it, `sub` gives the displacement between two positions, `mul` scales it, and\n"
   "`turn` rotates it. Positions are compared and found as whole values. There are\n"
   "no booleans: comparisons return 1 or 0. Truthy means anything except 0, the empty list and\n"
   "the empty string. `eq`, `ne` and `match` compare values of any kind (a character never\n"
   "equals a number); `lt` and `gt` need two numbers, two characters or two strings.\n"
   "The sum of an empty list is 0 and its product is 1.\n\n"
   (format "Brackets: `~a` opens a group and `~a` closes it.\n\n" (show 'open) (show 'close))
   "**Text constants.** Regional-indicator letters 🇦 … 🇿 stand for the capital letters A … Z.\n"
   "Directly adjacent letters form one text constant: 🇳🇴🇪🇱 is the text \"NOEL\" (a string, equal to\n"
   "the same word read from the input). A text constant is used like a number constant: before a\n"
   "function it fixes the left argument, and constants separated by spaces form a list.\n\n"
   (format "**Branches.** Inside a group, `~a` separates branches: `~a f ~a g ~a h ~a` is one function.\n"
           (show 'alt) (show 'open) (show 'alt) (show 'alt) (show 'close))
   "Called with one argument y it returns the list of every branch applied to y, so\n"
   (format "`F ~a ~a g ~a h ~a` is the fork F(g y, h y). Called as `x (…) y` it applies branch number x\n"
           (show 'spread) (show 'open) (show 'alt) (show 'close))
   "(counting from 0) to y alone, and the other branches are not run: this is how a program\n"
   "chooses between behaviours, for example by a number computed from the data. Each branch\n"
   "is a full pipeline.\n\n"
   (string-append*
    (for/list ([r '(fn mod1 mod2 digit minus slot)])
      (define info (assq r role-titles))
      (define es (filter (λ (e) (eq? (entry-role e) r)) registry))
      (string-append
       (format "## ~a\n\n~a\n\n" (cadr info) (caddr info))
       "| emoji | name | meaning |\n|---|---|---|\n"
       (string-append*
        (for/list ([e es])
          (format "| ~a | ~a | ~a |\n" (show (entry-name e)) (entry-name e) (cell (entry-doc e)))))
       "\n")))
   "Names in the tables are for explanation only; programs contain the emoji.\n\n"
   "## Worked example\n\n"
   "Input: two columns of integers. Part 1: sort each column, pair them up, sum the absolute\n"
   "differences. Part 2: sum of each left number times how often it occurs in the right column.\n\n"
   (if example-emoji
       (format "```\n~a\n```\n\n" example-emoji)
       "")
   "Read right to left, part 1 is: lines → ints of each line → zip (transpose into two columns)\n"
   "→ sort each column → zip (pair them back up) → subtract within each pair (sub spread, each)\n"
   "→ absolute value (monadic mod) → sum.\n\n"
   "## Running a program\n\n"
   "You are given a command that runs your program on an input file and prints each part.\n"
   "Errors in reading a program give the line and column of the offending glyph. Errors while\n"
   "running name the construct (emoji and name) in which they happened, innermost first; an\n"
   "error in one part is printed as that part's result and does not stop the other part.\n"))
