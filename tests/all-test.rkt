#lang racket/base
(require rackunit racket/list racket/file racket/runtime-path
         "../lang/lexer.rkt" "../lang/parser.rkt" "../lang/compile.rkt"
         "../lang/registry.rkt" "../lang/runtime.rkt" "../lang/spell.rkt" "../lang/days.rkt")

(define-runtime-path root "..")

;; run-spelled : String String -> (listof Value)
;; Compiles to a module file and loads it the way the CLI does (same runtime instance).
(define (run-spelled src input)
  (define f (make-temporary-file "grinch-test~a.rkt"))
  (call-with-output-file f #:exists 'truncate
    (λ (o) (write (compile-program (parse-program (lex-spelled src))) o)))
  (for/list ([p '(part1 part2)] #:when (dynamic-require f p (λ () #f)))
    ((dynamic-require f p) input)))

;; ---- registry ↔ runtime ------------------------------------------------------
(test-case "every fn and modifier has a runtime binding"
  (for ([e registry] #:when (memq (entry-role e) '(fn mod1 mod2)))
    (check-not-exn (λ () (dynamic-require (build-path root "lang" "runtime.rkt")
                                          (runtime-id (entry-name e))))
                   (format "~a" (entry-name e)))))

;; ---- lexer -------------------------------------------------------------------
(define table (glyph-table '(("🎄" sum) ("🧑‍🎄" lines) ("❄" ints) ("🎁" each)
                             ("1️⃣" digit1) ("2️⃣" digit2) ("📜" note))))

(test-case "multi-codepoint emoji are one token, variation selectors ignored"
  (check-equal? (map tok-name (car (lex-emoji "🎄🧑‍🎄❄️" table))) '(sum lines ints)))

(test-case "adjacent digits join, spaced digits do not, notes drop the line rest"
  (check-equal? (map tok-name (car (lex-emoji "1️⃣2️⃣ 1️⃣🎄📜🎄🎄" table))) '(12 1 sum)))

(test-case "a comment ignores everything after it, text included (v6)"
  (check-equal? (map tok-name (car (lex-emoji "🎄📜 not emoji: c, ä" table))) '(sum)))

(test-case "unknown glyph names its position"
  (check-exn #rx"line 2 col 2: unknown glyph" (λ () (lex-emoji "🎄\n🎄🐍" table))))

;; ---- parser ------------------------------------------------------------------
(define (parse1 s) (car (program-parts (parse-program (lex-spelled s)))))

(test-case "modifiers bind left to right, tighter than the pipeline"
  (check-equal? (parse1 "sum add fold each lines")
                (pipe (list (prim 'sum) (m1 'each (m1 'fold (prim 'add))) (prim 'lines)))))

(test-case "a number fixes the left argument of the whole following term"
  (check-equal? (parse1 "3 mod each")
                (pipe (list (section 3 (m1 'each (prim 'mod)))))))

(test-case "a 2-modifier's right operand keeps its own 1-modifiers (v4)"
  (check-equal? (parse1 "id also drop each")
                (pipe (list (m2 'also (prim 'id) (m1 'each (prim 'drop))))))
  (check-equal? (parse1 "( id also drop ) each")
                (pipe (list (m1 'each (pipe (list (m2 'also (prim 'id) (prim 'drop)))))))))

(test-case "a bracketed right operand is complete: later 1-modifiers apply to the whole term (v14)"
  (check-equal? (parse1 "id also ( drop ) each")
                (pipe (list (m1 'each (m2 'also (prim 'id) (pipe (list (prim 'drop))))))))
  (check-equal? (parse1 "id also drop each")                  ; unbracketed: unchanged (v4)
                (pipe (list (m2 'also (prim 'id) (m1 'each (prim 'drop)))))))

(test-case "run-time errors name the construct"
  (check-exn #rx"error in .*add ← inside .*spread: arity mismatch" (λ () (with-handlers ([exn:fail? (λ (e) (error (explain-error e)))])
                                            (run-spelled "add spread ints" "1 2 3 4 5")))))

(test-case "2-modifier takes an atom or a number on the right"
  (check-equal? (parse1 "add over ( sum lines ) mul power 3")
                (pipe (list (m2 'over (prim 'add) (pipe (list (prim 'sum) (prim 'lines))))
                            (m2 'power (prim 'mul) (lit 3))))))

(test-case "definitions and parts"
  (define p (parse-program (lex-spelled "slotA is sum ints\n\nslotA lines\nlength lines")))
  (check-equal? (map def-name (program-defs p)) '(slotA))
  (check-equal? (length (program-parts p)) 2))

(test-case "space-separated numbers form one list constant"
  (check-equal? (parse1 "1 2 3 find chars")
                (pipe (list (section '(1 2 3) (prim 'find)) (prim 'chars)))))

(test-case "list constants survive emoji round trip and compile"
  (define pairs '(("🍐" digit1) ("🕊️" digit2) ("🌟" find) ("✨" chars)))
  (check-equal? (map tok-name (car (lex-emoji (unspell "12 1 find chars" pairs) (glyph-table pairs))))
                '(12 1 find chars))
  (check-equal? (run-spelled "97 98 99 find code chars" "cab\n") '((2 0 1))))

(test-case "parse errors"
  (check-exn #rx"never closed" (λ () (parse1 "sum ( ints")))
  (check-exn #rx"needs a function" (λ () (parse1 "sum 3")))
  (check-exn #rx"at most two parts" (λ () (parse-program (lex-spelled "sum\nsum\nsum")))))

;; ---- primitives --------------------------------------------------------------
(test-case "text"
  (check-equal? (g:ints "a-3,b 12\n") '(-3 12))
  (check-equal? (g:lines "ab\ncd\n") '("ab" "cd"))
  (check-equal? (g:ints (g:lines "1 2\n3 4\n")) '((1 2) (3 4)))
  (check-equal? (g:paragraphs "a\nb\n\nc\n") '("a\nb" "c"))
  (check-equal? (g:grid "ab\ncd") '((#\a #\b) (#\c #\d)))
  (check-equal? (g:chars "ab\n") '(#\a #\b))
  (check-equal? (g:code '(#\a 98)) '(97 #\b)))

(test-case "arithmetic pervades and follows APL argument order"
  (check-equal? (g:add 1 '(1 2)) '(2 3))
  (check-equal? (g:sub 10 '(1 2)) '(9 8))
  (check-equal? (g:mod 3 10) 1)
  (check-equal? (g:mod '(-4 4)) '(4 4))
  (check-equal? (g:div 7 2) 3)
  (check-equal? (g:lt 1 '(0 1 2)) '(0 0 1))
  (check-equal? (g:min '(3 1 2)) 1))

(test-case "lists"
  (check-equal? (g:zip '((1 2) (3 4) (5 6))) '((1 3 5) (2 4 6)))
  (check-equal? (g:windows '(1 2 3)) '((1 2) (2 3)))
  (check-equal? (g:windows 3 '(1 2 3 4)) '((1 2 3) (2 3 4)))
  (check-equal? (g:pick -1 '(1 2 3)) 3)
  (check-equal? (g:count '(3 9) '(3 3 1)) '(2 0))
  (check-equal? (g:count '(5 7 5 9 7 5)) '(3 2 1))   ; lined up with unique: 5 7 9
  (check-equal? (g:range 3 1) '(3 2 1))
  (check-equal? (g:sort '((2 1) (1 5) (1 2))) '((1 2) (1 5) (2 1)))
  (check-equal? (g:sort '(3 1 2) '(a b c)) '(b c a))
  (check-equal? (g:find '(5 6 7) '(7 5 9)) '(2 0 3))   ; absent → length
  (check-equal? (g:find '(0 1 0 1)) '(1 3)))

(test-case "modifiers"
  (check-equal? ((g:fold g:sub) '(10 1 2)) 7)          ; (10-1)-2: left fold, (acc item)
  (check-equal? ((g:fold g:sub) 0 '(1 2)) -3)
  (check-equal? ((g:scan g:add) '(1 2 3)) '(1 3 6))
  (check-equal? ((g:each g:mul) 3 '(1 2)) '(3 6))
  (check-equal? ((g:keep (g:section 1 g:lt)) '(0 1 2 3)) '(2 3))
  (check-equal? ((g:table g:mul) '(1 2) '(3 4)) '((3 4) (6 8)))
  (check-equal? ((g:fixpoint (λ (x) (min 10 (* 2 x)))) 1) 10)
  (check-equal? ((g:power (g:section 2 g:mul) 3) 1) 8)
  (check-equal? ((g:swap g:sub) 1 10) 9)
  (check-equal? ((g:also g:sum g:length) '(1 2 3)) '(6 3))
  (check-equal? ((g:compose g:sum g:ints) "1 2 3") 6)
  (check-equal? ((g:with g:sub g:drop) 1 '(5 7 8)) '(-6 -7))       ; x - (x drop y)
  (check-equal? ((g:with g:concat g:reverse) '(1 2)) '(1 2 2 1))   ; monadic hook: y f (g y)
  (check-equal? (g:box 5) '(5))
  (check-equal? (g:box 1 2) '(1 2)))

(test-case "cheapest (v23)"
  (check-equal? (g:paragraphs "a\nb\n\n\nc\n\nd\n") '("a\nb" "c" "d"))
  (check-equal? (run-spelled "add spread ( ( 7 left ) also ( 1 2 3 left ) ) fold 0 0 left" "") '((8 9 10)))   ; sections called dyadically keep their constant
  (define es '((a b 4) (a c 1) (c b 2) (b d 1) (c d 7) (e a 1)))
  (check-equal? (g:cheapest es '((a 0))) (hash 'a 0 'c 1 'b 3 'd 4))
  (check-equal? (g:cheapest es '((a 5) (d 0))) (hash 'a 5 'c 6 'b 8 'd 0))   ; several starts
  (check-equal? (g:cheapest es '((z 0))) (hash 'z 0))
  (check-exn #rx"weight >= 0" (λ () (g:cheapest '((a b -1)) '((a 0)))))
  ;; against Floyd–Warshall on random graphs
  (for ([t 60])
    (define n 7)
    (define es (for/list ([k 18]) (list (random n) (random n) (random 10))))
    (define fw (for*/hash ([i n] [j n]) (values (cons i j) (if (= i j) 0 (expt 10 9)))))
    (define fw1 (for/fold ([m fw]) ([e es]) (hash-update m (cons (car e) (cadr e)) (λ (v) (min v (caddr e))))))
    (define fw2 (for*/fold ([m fw1]) ([k n] [i n] [j n])
                  (hash-set m (cons i j) (min (hash-ref m (cons i j)) (+ (hash-ref m (cons i k)) (hash-ref m (cons k j)))))))
    (define got (g:cheapest es '((0 0))))
    (for ([j n])
      (check-equal? (hash-ref got j (expt 10 9)) (hash-ref fw2 (cons 0 j))))))

(test-case "spans (v22)"
  (check-equal? (g:spans '((5 9) (1 2) (3 3) (8 12) (7 6))) '((1 3) (5 12)))
  (check-equal? (g:spans '()) '())
  (check-equal? (g:spans '((4 2) (20 30) (9 1))) '((20 30)))        ; empty ranges are dropped
  (check-equal? (g:spans '((1 3) (5 12)) '((0 1) (3 6) (9 20))) '((1 1) (3 3) (5 6) (9 12)))
  (check-equal? (g:spans '((4 2)) '((0 9))) '())
  ;; against brute force on random sets
  (define (members rs) (for*/list ([r rs] [v (in-range (car r) (add1 (cadr r)))]) v))
  (define (as-set rs) (sort (remove-duplicates (members rs)) <))
  (for ([t 300])
    (define (rnd) (for/list ([k (random 5)]) (list (- (random 30) 10) (- (random 30) 10))))
    (define a (rnd)) (define b (rnd))
    (check-equal? (members (g:spans a)) (as-set a))
    (check-equal? (members (g:spans a b)) (filter (λ (v) (member v (as-set b))) (as-set a)))))

(test-case "negative constants (v21)"
  (check-equal? (run-spelled "-5 add length lines" "a\nb") '(-3))
  (check-equal? (run-spelled "-1 2 -30 mul length lines" "a\nb") '((-2 4 -60)))
  (check-equal? (spell (unspell "-407 sub id")) "-407 sub id")
  (check-exn #rx"minus sign must be directly followed by digits"
             (λ () (lex-emoji "🥶 🍐" (hash "🥶" 'minus "🍐" 'digit1)))))

(test-case "trek (v20)"
  (define next (λ (s) (list (+ s 1) (* s 2))))
  (define (bfs-h target) (λ (s) (if (= s target) 0 1)))
  (check-equal? ((g:trek next (bfs-h 10)) 1) 4)                 ; 1 2 4 5 10
  (check-equal? ((g:trek next (bfs-h 1)) 1) 0)
  (check-equal? ((g:trek (λ (s) '()) (bfs-h 5)) 1) -1)         ; unreachable
  ;; a bounded line 0..20 with steps ±1 and ×3: A* with an admissible bound agrees with BFS
  (define (nx s) (filter (λ (v) (<= 0 v 20)) (list (- s 1) (+ s 1) (* s 3))))
  (for ([t (in-range 0 21)])
    (check-equal? ((g:trek nx (λ (s) (if (> s t) (- s t) (if (= s t) 0 1)))) 1)
                  ((g:trek nx (bfs-h t)) 1)))
  (check-equal? ((g:trek (λ (x s) (list (+ s x))) (λ (x s) (if (>= s 12) 0 1))) 4 0) 3)
  ;; an admissible but inconsistent bound: C (3) is first reached the long way (0 2 4 3) and
  ;; must be improved when A (1) is expanded later; the goal 7 is 5 steps away (0 1 3 5 6 7)
  (define edges (hash 0 '(1 2) 1 '(3) 2 '(4) 4 '(3) 3 '(5) 5 '(6) 6 '(7) 7 '()))
  (check-equal? ((g:trek (λ (s) (hash-ref edges s)) (λ (s) (case s [(7) 0] [(1) 4] [else 1]))) 0) 5))

(test-case "lattice and assign (v19)"
  (define l (g:lattice '((1 1 0) (0 1 1))))
  (check-equal? (g:nodes l) (list 0 0+i 1+i 1+2i))
  (check-equal? (g:at l 0+i) (list 0 1+i))
  (check-equal? (g:bfs l 0) '(0 1 2 3))
  (check-equal? (g:assign '((4 1 3) (2 0 5) (3 2 2))) 5)
  (check-equal? (g:assign '((1 9) (9 1) (5 5))) 2)            ; more rows than columns
  (check-equal? (g:assign '((7 3 9 1))) 1)
  (check-exn #rx"at: the left argument must be a map" (λ () (g:at (list 1 2) 1)))
  (check-equal? (g:assign '((10 19 8 15) (10 18 7 17) (13 16 9 14) (12 19 8 18))) 49)
  (define (brute m)                                   ; every injection of rows into columns
    (let go ([rows m] [free (range (length (car m)))])
      (if (null? rows) 0
          (for/fold ([best +inf.0]) ([j free])
            (min best (+ (list-ref (car rows) j) (go (cdr rows) (remove j free))))))))
  (for ([seed 40])
    (random-seed seed)
    (define n (+ 1 (random 5)))
    (define w (+ n (random 3)))
    (define m (for/list ([_ n]) (for/list ([_ w]) (random 30))))
    (check-equal? (g:assign m) (inexact->exact (brute m)))))

(test-case "comps (v18)"
  (define m (g:dict (list (list 5 (list 1)) (list 2 (list 3)) (list 4 '()) (list 3 '()))))
  (define c (g:comps m))
  (check-equal? (map (λ (k) (g:at c k)) '(1 2 3 4 5)) '(0 1 1 2 0))
  (define chain (g:dict (list (list 1 (list 2)) (list 3 (list 2)) (list 4 (list 3)))))
  (check-equal? (map (λ (k) (g:at (g:comps chain) k)) '(1 2 3 4)) '(0 0 0 0))
  (check-equal? (g:turn '(0 1 2 3) -1) '(-1 +i 1 -i)))

(test-case "near and in (v17)"
  (define g '((1 2 3) (4 5 6)))
  (check-equal? (g:near 0 g) '(((0 2 4 0) (0 3 5 1) (0 0 6 2)) ((1 5 0 0) (2 6 0 4) (3 0 0 5))))
  (check-equal? (g:near g) '(((2 4) (3 5 1) (6 2)) ((1 5) (2 6 4) (3 5))))
  (check-equal? (g:in 2 '(1 2 3)) 1)
  (check-equal? (g:in '(1 2) '(1 2 3)) 0)
  (check-equal? (g:in '(1 2) '((1 2) 3)) 1)
  (check-equal? (g:in #\b "abc") 1))

(test-case "bisect (v16)"
  (check-equal? ((g:bisect (λ (n) (g:gt (* n n) 1000000000000000000000))) 0) 31622776602)
  (check-equal? ((g:bisect (λ (n) (g:gt n 4))) 0) 5)
  (check-equal? (g:length "abc") 3)
  (check-equal? (g:pick -1 "abc") #\c)
  (check-equal? (g:pick '(0 -1 1) "abc") "acb")
  (check-equal? ((g:bisect (λ (n) (g:gt n 4))) 9) 9)            ; already true at the start
  (check-equal? ((g:bisect (λ (n) (g:gt n 4))) 4) 5)
  (check-equal? ((g:bisect (λ (x n) (g:lt x (* n n)))) 50 0) 8))   ; dyadic

(test-case "until and joining text (v15)"
  (check-equal? ((g:until (λ (v) (g:mul v 2)) (λ (v) (g:gt v 100))) 3) 192)
  (check-equal? ((g:until (λ (v) (g:mul v 2)) (λ (v) (g:gt v 1))) 5) 5)   ; tested first
  (check-equal? ((g:until (λ (x v) (g:add x v)) (λ (x v) (g:lt x v))) 10 0) 20)
  (check-equal? (g:concat (list #\a "bc" #\d)) "abcd")
  (check-equal? (g:concat '((1 2) (3))) '(1 2 3)))

(test-case "solve: linear equations (v14)"
  ;; x + y = 10, x - y = 2  →  x 6, y 4
  (define m (g:solve (list (list (list "x" "y") (list 1 1) 10) (list (list "x" "y") (list 1 -1) 2))))
  (check-equal? (g:at m "x") 6)
  (check-equal? (g:at m "y") 4)
  ;; 2z - a - b = 0 twice with different a: unknown b cancels, a = c
  (define m2 (g:solve (list (list (list "z" "a" "b") (list 2 -1 -1) 0) (list (list "z" "c" "b") (list 2 -1 -1) 0) (list (list "c") (list 1) 7+3i))))
  (check-equal? (g:at m2 "a") 7+3i)
  (check-equal? (g:at m2 "b") '())                           ; free: not in the map
  (check-equal? (g:at (g:solve (list (list (list "p" "p") (list 1 1) 8))) "p") 4)   ; repeated variable summed
  (check-exn #rx"contradict" (λ () (g:solve (list (list (list "x") (list 1) 1) (list (list "x") (list 1) 2))))))

(test-case "maps and text constants (v13)"
  (define m (g:dict '(("A" 1) ("B" 2) ("A" 3))))
  (check-equal? (g:at m "A") 3)                           ; later pair wins
  (check-equal? (g:at m '("B" "Z")) '(2 ()))              ; absent → empty list
  (check-equal? (g:nodes m) '("A" "B"))
  (check-equal? (g:at (g:dict '(1 2) '(10 20)) 2) 20)
  (check-equal? (g:add (g:at m "Z") 5) '())                ; absence propagates
  (check-equal? (run-spelled "\"AB\" eq words" "AB CD AB") '((1 0 1)))
  (check-equal? (map tok-name (car (lex-emoji "🇸🇭🇴🇻🇪🇱 🇦🎄" table))) (list "SHOVEL" "A" (quote sum))))

(test-case "flip and position division (v12)"
  (check-equal? (g:flip 3+4i) 3-4i)
  (check-equal? (g:flip '(1+2i 5)) '(1-2i 5))
  (check-equal? (g:div 1+7i 1+2i) 3+1i)              ; exact quotient of positions
  (check-equal? (g:div 7+3i 2) 3+1i)                  ; each part floored
  (check-equal? (g:div 7 2) 3)
  (check-equal? (g:turn 2 (g:flip 1+2i)) (g:flip (g:turn 2 1+2i))))

(test-case "graphs (v11)"
  ;; the example grid  4-9-2 / 1-6-5 / 3-8-7
  (define g (g:graph '((7 8) (6 9 8) (1 4 6) (5 7 6 2) (9 2 4) (3 1) (8 3))))
  (check-equal? (g:nodes g) '(1 2 3 4 5 6 7 8 9))
  (check-equal? (g:at g 6) '(1 5 8 9))
  (check-equal? (g:at g '(3 7)) '((1 8) (5 8)))
  (check-equal? (g:bfs g 4) '(1 2 2 0 3 2 4 3 1))
  (check-equal? (g:bfs g '(4 7)) '(1 2 2 0 1 2 0 1 1))
  (check-equal? (g:bfs (g:graph '((1 2) (3 4))) 1) '(0 1 -1 -1))
  (check-equal? (g:at (g:graph 1 '((1 2)))) '((2) ())))

(test-case "by: a selector picks a branch, which sees both arguments (v10)"
  (define cap (g:by (g:fan (λ (x y) y) (λ (x y) x)) (λ (x y) (g:lt 9999 y))))
  (check-equal? (cap 8192 16384) 8192)
  (check-equal? (cap 4096 8192) 8192)
  (check-equal? ((g:by (g:fan g:length g:sum) (λ (y) (g:gt (g:length y) 2))) '(5 5 5)) 15)
  (check-equal? (run-spelled "( length alt sum ) by ( 2 lt length )" '(5 5 5)) '(15)))

(test-case "branches, digits, replace (v9)"
  (define f (g:fan (λ (y) (g:add y 1)) (λ (y) (g:mul y 10)) (λ (y) (error "never run"))))
  (check-equal? ((g:fan (λ (y) (g:add y 1)) (λ (y) (g:mul y 10))) 4) '(5 40))  ; monadic: every branch
  (check-equal? (f 1 4) 40)                                            ; dyadic: branch x only
  (check-equal? (f 0 4) 5)
  (check-equal? (g:digits 2 6) '(1 1 0))
  (check-equal? (g:digits 0) '(0))
  (check-equal? (g:digits '(12 3)) '((1 2) (3)))
  (check-equal? (g:undigits 8 '(1 7 3)) 123)
  (check-equal? (g:undigits '()) 0)
  (check-equal? (g:replace '(1 8) '(1 0 1)) '(8 0 8))
  (check-equal? (g:replace '((1 2) (9)) '(1 2 1 2 3)) '(9 9 3))
  (check-equal? (g:replace '((1 1) (5)) '(1 1 1)) '(5 1))               ; no overlaps
  (check-equal? (run-spelled "add spread ( sum alt length )" '(1 2 3)) '(9))
  (check-equal? (run-spelled "1 ( length alt sum )" '(1 2 3)) '(6)))

(test-case "seek stops at the first match (v8)"
  (check-equal? ((g:seek (λ (v) (g:gt v 2))) '(1 5 3 9)) 5)
  (check-equal? ((g:seek (λ (v) (g:gt v 20))) '(1 5)) '())
  (check-equal? ((g:seek g:lt) 4 '(1 5 3 9)) 5)                       ; dyadic: f x y_i
  (define seen 0)
  ((g:seek (λ (v) (set! seen (add1 seen)) (g:eq v 2))) '(1 2 3 4))
  (check-equal? seen 2))

(test-case "group and across (v7)"
  (check-equal? (g:group '(1 0 1 2) '(a b c d)) '((a c) (b) (d)))
  (check-equal? (g:group '(5 3 5)) '((5 5) (3)))
  (check-equal? ((g:across g:take) '(1 2) '(a b c)) '((a) (a b)))   ; y fixed, x varies
  (check-equal? ((g:across g:add) '(1 2) '(10 20)) '((11 21) (12 22)))
  (check-equal? (g:sub '(5 6) '(1)) '(4))                           ; still: shorter list wins
  (check-exn #rx"across: the left argument must be a list" (λ () ((g:across g:add) 3 '(1 2)))))

(test-case "robustness (v6)"
  (check-equal? (g:drop 5 '(1 2)) '())
  (check-equal? (g:drop -5 '(1 2)) '())
  (check-equal? (g:take 5 '(1 2)) '(1 2))
  (check-equal? (g:take -1 '(1 2)) '(2))
  (check-equal? (g:sum 7) 7)
  (check-equal? (g:sum '()) 0)
  (check-equal? (g:min 3) 3)
  (check-equal? (g:left 1 2) 1))

(test-case "grid positions are Gaussian integers (v5)"
  (check-equal? (g:find '((0 1) (1 0))) (list 0+1i 1))      ; (0,1) and (1,0)
  (check-equal? (g:turn 0+1i) 1)                            ; right → down
  (check-equal? (g:turn '(1 0+1i)) (list 0-1i 1))           ; down → left
  (check-equal? (g:turn 2 1+2i) -1-2i)
  (check-equal? (g:parts (list 2+3i)) '((2 3)))
  (check-equal? (g:parts 2 3) 2+3i)
  (check-equal? (g:sort (list 1+2i 0+5i 1)) (list 0+5i 1 1+2i)))

(test-case "pairing stops at the shorter list"
  (check-equal? (g:sub '(5 7 9) '(1 2)) '(4 5))
  (check-equal? (g:mul '((1 2 3) (4 5 6)) '((1 1))) '((1 2)))
  (check-equal? ((g:each g:add) '(1 2 3) '(10 20)) '(11 22))
  (check-equal? (g:zip '(1 2 3) '(a b)) '((1 a) (2 b))))

;; ---- end to end ---------------------------------------------------------------
;; AoC 2024 day 1 example (answers 11 and 31): a known puzzle to prove the pipeline.
(define sample "3   4\n4   3\n2   5\n1   3\n3   9\n3   3\n")
(define aoc2024-day1
  "# part 1: pair the sorted columns, sum the distances
   sum mod sub spread each zip sort each zip ints lines
   # part 2: each left number times how often it appears on the right
   sum mul spread pick also ( count spread ) zip ints lines")

(test-case "a whole program runs"
  (check-equal? (run-spelled aoc2024-day1 sample) '(11 31)))

(test-case "helpers defined with `is`, in any order"
  (check-equal? (run-spelled "slotA lines\nslotA is length" "a\nb\n") '(2)))

(test-case "spell and unspell round-trip"
  (define pairs '(("🎄" sum) ("❄️" ints) ("1️⃣" digit1) ("2️⃣" digit2) ("➕" add) ("🎁" each)))
  (define emoji (unspell "sum 12 add each ints\n" pairs))
  (check-equal? emoji "🎄1️⃣2️⃣➕🎁❄️\n")
  (check-equal? (map tok-name (car (lex-emoji emoji (glyph-table pairs)))) '(sum 12 add each ints)))

;; ---- solved days: regressions --------------------------------------------------
;; Every solved day must still produce its known example answers after any
;; language change.
(for ([d (solved-days)])
  (test-case (format "~a examples" (day-tag d))
    (for ([row (check-day d)])
      (define-values (stem part got want) (apply values row))
      (when want (check-equal? got want (format "~a part ~a" stem part))))))
