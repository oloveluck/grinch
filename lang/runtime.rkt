#lang racket/base
;; Everything a compiled .grinch program needs at run time.
(require racket/port racket/string
         "prims/core.rkt" "prims/text.rkt" "prims/arith.rkt" "prims/list.rkt" "prims/mods.rkt" "prims/graph.rkt" "prims/solve.rkt")
(provide (all-from-out "prims/text.rkt" "prims/arith.rkt" "prims/list.rkt" "prims/mods.rkt" "prims/graph.rkt" "prims/solve.rkt")
         g:main show g:named explain-error)

;; g:named : String Procedure -> Procedure
;; Marks the dynamic extent of each call with the construct's label (cheap).
(define construct-key (make-continuation-mark-key 'grinch-construct))
;; The call is deliberately not in tail position, so nested constructs keep their own
;; marks and an error can show the whole chain.
(define ((g:named label f) . args)
  (let ([v (with-continuation-mark construct-key label (apply f args))]) v))

;; explain-error : exn -> String
;; Names the constructs that were running, innermost first, and the first line of the
;; underlying message without internal file paths.
(define (explain-error e)
  (define chain (remove-adjacent-dups
                 (continuation-mark-set->list (exn-continuation-marks e) construct-key)))
  (define msg (regexp-replace #px"^\\S*[.]rkt:\\d+:\\d+: "
                              (car (regexp-split #rx"\n" (exn-message e))) ""))
  (if (null? chain)
      msg
      (format "error in ~a: ~a"
              (string-join (take-up-to chain 4) " ← inside ") msg)))

(define (remove-adjacent-dups xs)
  (for/fold ([acc '()] #:result (reverse acc)) ([x xs])
    (if (and (pair? acc) (equal? (car acc) x)) acc (cons x acc))))
(define (take-up-to xs n) (if (or (null? xs) (zero? n)) '() (cons (car xs) (take-up-to (cdr xs) (sub1 n)))))

;; show : Value -> String   (how an answer is printed)
(define (show v)
  (cond [(string? v) v]
        [(char? v) (string v)]
        [(list? v) (format "~a" (map show v))]
        [else (format "~a" v)]))

;; g:main : (String -> Value) ... -> Void
;; Entry point of a compiled binary: input file from argv[0], else stdin.
(define (g:main . parts)
  (define args (current-command-line-arguments))
  (define input
    (if (> (vector-length args) 0)
        (call-with-input-file (vector-ref args 0) port->string)
        (port->string (current-input-port))))
  (for ([p parts] [i (in-naturals 1)])
    (printf "part ~a: ~a\n" i
            (with-handlers ([exn:fail? (λ (e) (explain-error e))]) (show (p input))))))
