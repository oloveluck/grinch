#lang racket/base
;; Modifiers: they take functions (and for `power`, a number) and return a
;; function. Every result works monadically and dyadically, so a section like
;; `0 add fold` (fold with initial value 0) or `3 mul each` just works.
(require racket/list "core.rkt")
(provide g:fan g:seek g:bisect g:across g:each g:fold g:scan g:table g:fixpoint g:swap g:spread g:keep
         g:over g:also g:power g:with g:by g:until
         g:section g:compose)

;; ---- 1-modifiers -----------------------------------------------------------

;; each: map f over a list; dyadic extends a non-list argument.
(define (g:each f)
  (case-lambda
    [(xs) (map f xs)]
    [(x y) (cond [(and (list? x) (list? y)) (map2-short f x y)]
                 [(list? y) (map (λ (b) (f x b)) y)]
                 [else (map (λ (a) (f a y)) x)])]))

;; fan: ( f alt g alt h ). Monadic: the list of every branch applied to y (so `F spread ( g alt h )`
;; is a fork). Dyadic: branch number x (from 0) applied to y alone; other branches never run.
(define (g:fan . fs)
  (define v (list->vector fs))
  (case-lambda [(y) (map (λ (f) (f y)) fs)]
               [(k y) ((vector-ref v k) y)]
               [(k x y) ((vector-ref v k) x y)]))   ; used by `by`

;; until: `f until p` applies f repeatedly until p holds, testing before each step (so a value
;; that already satisfies p is returned unchanged). Dyadic: x is passed to both: w ↦ f(x, w)
;; and p(x, w).
(define (g:until f p)
  (case-lambda
    [(v) (let loop ([v v]) (if (truthy? (p v)) v (loop (f v))))]
    [(x v) (let loop ([v v]) (if (truthy? (p x v)) v (loop (f x v))))]))

;; by: `F by p`, F a group with branches: the branch numbered p(args) applied to the same
;; arguments (monadic: branch p(y) on y; dyadic: branch p(x, y) on x and y).
(define (g:by f p)
  (define (pick-branch . args)
    (define k (apply p args))
    (unless (exact-nonnegative-integer? k)
      (error 'grinch "by: the selector gave ~a, not a branch number" k))
    (apply f k args))
  (case-lambda [(y) (pick-branch y)] [(x y) (pick-branch x y)]))

;; seek: the first item of the list y for which f holds (dyadic: f x y_i), or () if none.
;; Stops at the first match, so it is the way to search a large candidate range.
;; bisect: `p bisect y` = the least integer n ≥ y such that p(n) is truthy, assuming p is
;; monotone (false … false true … true). Doubling then halving: O(log n) calls of p.
;; Dyadic `x (p bisect) y` tests p(x, n). Monadic with no start: use 0 as y.
(define (g:bisect p)
  (define (least t lo)                       ; t : n -> bool, monotone; least n ≥ lo with t n
    (if (t lo)
        lo
        (let up ([ok (+ lo 1)] [bad lo])     ; invariant: (t bad) false
          (if (t ok)
              (let down ([bad bad] [ok ok])  ; (t bad) false, (t ok) true
                (if (= (- ok bad) 1) ok
                    (let ([m (quotient (+ bad ok) 2)])
                      (if (t m) (down bad m) (down m ok)))))
              (up (+ bad (* 2 (- ok bad)) 1) ok)))))
  (case-lambda
    [(y) (least (λ (n) (truthy? (p n))) y)]
    [(x y) (least (λ (n) (truthy? (p x n))) y)]))

(define (g:seek f)
  (define (first-where ok? ys) (or (for/first ([v ys] #:when (truthy? (ok? v))) v) '()))
  (case-lambda [(ys) (first-where f ys)] [(x ys) (first-where (λ (v) (f x v)) ys)]))

;; across: dyadic: f(x_i, y) for every item of the list x, with y fixed. Monadic: like each.
(define (g:across f)
  (define (need-list v side)
    (unless (list? v) (error 'grinch "across: the ~a argument must be a list, got ~a" side v)))
  (case-lambda [(xs) (need-list xs "right") (map f xs)]
               [(xs y) (need-list xs "left") (map (λ (x) (f x y)) xs)]))

;; fold: left fold, f called as (acc item). Monadic starts from the first item.
(define (fold-left f init xs) (for/fold ([acc init]) ([x xs]) (f acc x)))
(define (g:fold f)
  (case-lambda
    [(xs) (fold-left f (car xs) (cdr xs))]
    [(init xs) (fold-left f init xs)]))

;; scan: like fold, but keeps every intermediate accumulator.
(define (scan-left f init xs)
  (reverse (for/fold ([acc (list init)]) ([x xs]) (cons (f (car acc) x) acc))))
(define (g:scan f)
  (case-lambda
    [(xs) (scan-left f (car xs) (cdr xs))]
    [(init xs) (cdr (scan-left f init xs))]))

;; table: outer product, rows from the left argument. Monadic: x table x.
(define (g:table f)
  (define (outer xs ys) (for/list ([a xs]) (for/list ([b ys]) (f a b))))
  (case-lambda [(xs) (outer xs xs)] [(xs ys) (outer xs ys)]))

;; fixpoint: apply f until the value stops changing. Dyadic fixes x as left arg.
(define (iterate-fix g v) (let loop ([v v]) (define w (g v)) (if (equal? v w) v (loop w))))
(define (g:fixpoint f)
  (case-lambda [(v) (iterate-fix f v)] [(x v) (iterate-fix (λ (w) (f x w)) v)]))

;; swap: dyadic flips arguments; monadic uses the argument twice (f x x).
(define (g:swap f) (case-lambda [(x) (f x x)] [(x y) (f y x)]))

;; spread: apply f to the items of a list as its arguments.
(define (g:spread f)
  (case-lambda [(xs) (apply f xs)] [(x ys) (apply f x ys)]))

;; keep: filter by predicate f (truthy results kept). Dyadic: (f x item).
(define (g:keep f)
  (case-lambda [(xs) (filter (λ (v) (truthy? (f v))) xs)]
               [(x ys) (filter (λ (v) (truthy? (f x v))) ys)]))

;; ---- 2-modifiers -----------------------------------------------------------

;; over: f over g = preprocess each argument with g, then f.
(define (g:over f g)
  (case-lambda [(x) (f (g x))] [(x y) (f (g x) (g y))]))

;; also: f also g = both results, as a two-item list.
(define (g:also f g)
  (case-lambda [(x) (list (f x) (g x))] [(x y) (list (f x y) (g x y))]))

;; power: f power n = apply f n times (n is a number, or a function of the argument).
(define (repeat f n v) (for/fold ([v v]) ([_ (in-range n)]) (f v)))
(define (g:power f n)
  (case-lambda
    [(v) (repeat f (if (procedure? n) (n v) n) v)]
    [(x v) (repeat (λ (w) (f x w)) (if (procedure? n) (n x v) n) v)]))

;; with: f with g = x f (x g y): the left argument is used twice (J's hook).
;; Monadic: y f (g y).
(define (g:with f g)
  (case-lambda [(y) (f y (g y))] [(x y) (f x (g x y))]))

;; ---- structure ---------------------------------------------------------------

;; section: `n f` fixes n as f's left argument.
(define ((g:section n f) y) (f n y))

;; compose: a pipeline `f g h` is f(g(h ...)); the rightmost takes all arguments.
(define (g:compose . fs)
  (define rfs (reverse fs))
  (define first-f (car rfs))
  (define rest-fs (cdr rfs))
  (λ args (for/fold ([v (apply first-f args)]) ([f rest-fs]) (f v))))
