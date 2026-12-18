#lang racket/base
;; Shared helpers for primitives: truthiness and pervasion (scalar functions
;; reach into nested lists automatically, as in APL).
(provide truthy? bool pervade1 pervade2 mono-only dyad-only value<? map2-short)

;; map2-short : (A B -> C) (listof A) (listof B) -> (listof C)   stops at the shorter list
;; (No one-item extension: it contradicts shift-and-compare on grids, where a shifted grid
;; can be down to one row. Mapping over x with y fixed is the `across` modifier.)
(define (map2-short f xs ys)
  (let loop ([xs xs] [ys ys] [acc '()])
    (if (or (null? xs) (null? ys)) (reverse acc) (loop (cdr xs) (cdr ys) (cons (f (car xs) (car ys)) acc)))))

;; Value is one of: exact integer, char, string, (listof Value), hash.
;; truthy? : Value -> Boolean   (0, empty list and "" are false)
(define (truthy? v)
  (not (or (eqv? v 0) (null? v) (equal? v "") (eq? v #f))))

;; bool : Boolean -> (U 0 1)
(define (bool b) (if b 1 0))

;; pervade1 : (Atom -> Value) -> (Value -> Value)
(define (pervade1 f)
  (define (go x) (if (pair? x) (map go x) (if (null? x) '() (f x))))
  go)

;; pervade2 : (Atom Atom -> Value) -> (Value Value -> Value)
;; list×list pairs items up to the shorter length; list×atom extends the atom.
(define (pervade2 f)
  (define (go x y)
    (cond [(and (list? x) (list? y)) (map2-short go x y)]
          [(list? x) (map (λ (a) (go a y)) x)]
          [(list? y) (map (λ (b) (go x b)) y)]
          [else (f x y)]))
  go)

(define ((mono-only name) x y)
  (error 'grinch "~a takes one argument, got two" name))
(define ((dyad-only name) x)
  (error 'grinch "~a takes two arguments, got one" name))

;; value<? : Value Value -> Boolean   (numbers, chars, strings; lists lexicographic)
(define (value<? a b)
  (cond [(and (real? a) (real? b)) (< a b)]
        [(and (number? a) (number? b))          ; grid positions: by row, then column
         (or (< (real-part a) (real-part b))
             (and (= (real-part a) (real-part b)) (< (imag-part a) (imag-part b))))]
        [(and (char? a) (char? b)) (char<? a b)]
        [(and (string? a) (string? b)) (string<? a b)]
        [(and (list? a) (list? b))
         (cond [(null? b) #f]
               [(null? a) #t]
               [(value<? (car a) (car b)) #t]
               [(value<? (car b) (car a)) #f]
               [else (value<? (cdr a) (cdr b))])]
        [else (error 'grinch "cannot compare ~e and ~e" a b)]))
