#lang racket/base
;; solve: exact Gaussian elimination over linear equations.
;; An equation is a list (vars coefs const): Σ coef_k · var_k = const. Variables are any values
;; (names, numbers); coefficients are exact numbers; constants may be numbers or positions
;; (Gaussian numbers), so a 2-D system is solved as one. The result is a map from each
;; variable the equations determine to its value; undetermined variables are left out.
(require racket/list "core.rkt")
(provide g:solve)

;; terms : (listof var) (listof coef) -> (Hash var coef)   repeated vars are summed, zeros dropped
(define (terms vars coefs)
  (clean (for/fold ([h (hash)]) ([v vars] [c coefs]) (hash-update h v (λ (a) (+ a c)) 0))))
(define (clean h) (for/hash ([(k v) h] #:unless (zero? v)) (values k v)))

;; An equation is (cons coefs const). A row for pivot p is (cons others const): p + Σ others = const.
;; subst : eq var row -> eq   eliminate var from eq using its row
(define (subst eq v row)
  (define a (hash-ref (car eq) v #f))
  (if (not a)
      eq
      (cons (clean (for/fold ([h (hash-remove (car eq) v)]) ([(k c) (car row)])
                     (hash-update h k (λ (b) (- b (* a c))) 0)))
            (- (cdr eq) (* a (cdr row))))))

(define (eliminate eqs)
  (for/fold ([rows (hash)]) ([e eqs])
    (define reduced (for/fold ([e e]) ([v (hash-keys (car e))] #:when (hash-has-key? rows v))
                      (subst e v (hash-ref rows v))))
    (cond
      [(hash-empty? (car reduced))
       (unless (zero? (cdr reduced))
         (error 'grinch "solve: the equations contradict each other"))
       rows]
      [else
       (define p (car (sort (hash-keys (car reduced)) value<?)))
       (define a (hash-ref (car reduced) p))
       (define row (cons (for/hash ([(k c) (hash-remove (car reduced) p)]) (values k (/ c a)))
                         (/ (cdr reduced) a)))
       (hash-set (for/hash ([(q r) rows]) (values q (subst r p row))) p row)])))

(define g:solve
  (case-lambda
    [(eqs)
     (define rows (eliminate (for/list ([e eqs]) (cons (terms (car e) (cadr e)) (caddr e)))))
     (for/hash ([(p r) rows] #:when (hash-empty? (car r))) (values p (cdr r)))]
    [(x y) ((mono-only 'solve) x y)]))
