#lang racket/base
;; AST → a Racket module (s-expression). The module provides part1/part2 and
;; has a `main` submodule, so `raco exe` turns it into a standalone binary.
(require racket/match racket/runtime-path racket/pretty racket/file
         "parser.rkt" "registry.rkt" "lexer.rkt")
(provide compile-expr compile-program source->program write-module!)

(define-runtime-path runtime-path "runtime.rkt")

;; compile-expr : AST -> S-expr
;; Every primitive and modifier result is wrapped in g:named, which records the
;; construct in a continuation mark, so a run-time error can say where it happened.
(define current-glyphs (make-parameter #f))   ; name → emoji, set once per compile
(define (label n)
  (define g (hash-ref (or (current-glyphs) (glyph-names)) n #f))
  (format "~a ~a" (or g "") n))
(define (glyph-names) (for/hasheq ([p (load-glyphs)]) (values (cadr p) (car p))))

(define (compile-expr e)
  (match e
    [(prim n) `(g:named ,(label n) ,(runtime-id n))]
    [(ref n) n]
    [(lit n) n]
    [(m1 n f) `(g:named ,(label n) (,(runtime-id n) ,(compile-expr f)))]
    [(m2 n f g) `(g:named ,(label n) (,(runtime-id n) ,(compile-expr f) ,(compile-expr g)))]
    [(section n f) `(g:section ,(if (list? n) `(quote ,n) n) ,(compile-expr f))]
    [(fan bs) `(g:named ,(label 'alt) (g:fan ,@(map compile-expr bs)))]
    [(pipe (list one)) (compile-expr one)]
    [(pipe items) `(g:compose ,@(map compile-expr items))]))

;; compile-program : program -> S-expr   (a full `module` form)
(define (compile-program p)
  (parameterize ([current-glyphs (glyph-names)])
    (compile-program* p)))
(define (compile-program* p)
  (match-define (program defs parts) p)
  (define part-names (for/list ([i (in-range 1 (add1 (length parts)))])
                       (string->symbol (format "part~a" i))))
  `(module grinch-program racket/base
     (require (file ,(path->string (simplify-path runtime-path))))
     (provide ,@part-names)
     ;; helpers are eta-expanded so they may refer to each other in any order
     ,@(for/list ([d defs])
         `(define (,(def-name d) . args) (apply ,(compile-expr (def-body d)) args)))
     ,@(for/list ([n part-names] [body parts])
         `(define ,n ,(compile-expr body)))
     (module+ main (g:main ,@part-names))))

;; source->program : Path -> program   (.grinch is emoji, .spelled is names)
(define (source->program path)
  (define src (file->string path))
  (parse-program
   (if (regexp-match? #rx"[.]spelled$" (path->string path))
       (lex-spelled src)
       (lex-emoji src))))

;; write-module! : Path Path -> Void
(define (write-module! src out)
  (define mod (compile-program (source->program src)))
  (make-parent-directory* out)
  (call-with-output-file out #:exists 'truncate
    (λ (o)
      (displayln ";; generated from a grinch program, do not edit" o)
      (pretty-write mod o))))
