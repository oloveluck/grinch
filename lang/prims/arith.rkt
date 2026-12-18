#lang racket/base
;; Arithmetic and comparison. Dyadic forms pervade; monadic forms follow APL
;; (- negates, × is sign, ÷ reciprocal-floor, mod is abs). Argument order is
;; `x f y`, so a section `3 mod` means "y mod 3" and `1 sub` means "1 - y".
(require racket/list racket/math "core.rkt")
(provide g:add g:sub g:mul g:div g:mod g:min g:max
         g:eq g:ne g:lt g:gt g:match)

(define (arith name mono dyad)
  (case-lambda [(x) ((pervade1 mono) x)] [(x y) ((pervade2 dyad) x y)]))

(define g:add (arith 'add values +))
(define g:sub (arith 'sub - -))
(define g:mul (arith 'mul (λ (x) (exact-round (sgn x))) *))
;; floor of an exact quotient; for positions (Gaussian numbers) each part is floored.
(define (floor* q) (if (real? q) (floor q) (make-rectangular (floor (real-part q)) (floor (imag-part q)))))
(define g:div (arith 'div (λ (x) (floor* (/ 1 x))) (λ (x y) (floor* (/ x y)))))
(define g:mod (arith 'mod abs (λ (x y) (modulo y x))))

;; min / max: dyadic pervades, monadic reduces a list.
(define g:min (case-lambda [(xs) (if (list? xs) (apply min xs) xs)] [(x y) ((pervade2 min) x y)]))
(define g:max (case-lambda [(xs) (if (list? xs) (apply max xs) xs)] [(x y) ((pervade2 max) x y)]))

(define (cmp name f)
  (case-lambda [(x) ((dyad-only name) x)] [(x y) ((pervade2 (λ (a b) (bool (f a b)))) x y)]))

(define (atom=? a b) (equal? a b))
(define atom<? value<?)
(define g:eq (cmp 'eq atom=?))
(define g:ne (cmp 'ne (λ (a b) (not (atom=? a b)))))
(define g:lt (cmp 'lt atom<?))
(define g:gt (cmp 'gt (λ (a b) (atom<? b a))))

;; match: whole-value equality, no pervasion.
(define g:match
  (case-lambda [(x) ((dyad-only 'match) x)] [(x y) (bool (equal? x y))]))
