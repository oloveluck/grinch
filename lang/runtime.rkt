#lang racket/base
;; Everything a compiled .grinch program needs at run time.
(require racket/port
         "prims/core.rkt" "prims/text.rkt" "prims/arith.rkt" "prims/list.rkt" "prims/mods.rkt")
(provide (all-from-out "prims/text.rkt" "prims/arith.rkt" "prims/list.rkt" "prims/mods.rkt")
         g:main show)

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
    (printf "part ~a: ~a\n" i (show (p input)))))
