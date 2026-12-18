#lang racket/base
;; Convert between the two notations, and report on the glyph table.
(require racket/list racket/string racket/match racket/format "lexer.rkt" "registry.rkt")
(provide spell unspell glyph-report unassigned)

;; spell : String -> String   emoji source → abstract names
(define (spell src [table (glyph-table)])
  (string-join
   (for/list ([line (lex-emoji src table)])
     (string-join
      (for/list ([t line])
        (match (tok-name t)
          [(? exact-integer? n) (number->string n)]
          [(? string? s) (format "\"~a\"" s)]
          ['open "("] ['close ")"]
          [s (symbol->string s)]))
      " "))
   "\n"))

;; unspell : String -> String   abstract names → emoji (fails on unassigned names)
(define (unspell src [pairs (load-glyphs)])
  (define glyph-of (for/hasheq ([p pairs]) (values (cadr p) (car p))))
  (define (g name)
    (hash-ref glyph-of name (λ () (error 'unspell "no emoji assigned to ~a yet" name))))
  (string-join
   (for/list ([line (lex-spelled src)])
     (let loop ([ts line] [prev-num? #f] [acc '()])
       (match ts
         ['() (apply string-append (reverse acc))]
         [(cons (tok (? exact-integer? n) _ _) rest)
          (define digits (for/list ([c (number->string n)])
                           (if (char=? c #\-) (g 'minus) (g (string->symbol (format "digit~a" c))))))
          (loop rest #t (cons (string-append (if prev-num? " " "") (apply string-append digits)) acc))]
         [(cons (tok (? string? s) _ _) rest)
          (define letters (list->string (for/list ([c s]) (integer->char (+ #x1F1E6 (- (char->integer c) 65))))))
          (loop rest #t (cons (string-append (if prev-num? " " "") letters) acc))]
         [(cons (tok name _ _) rest) (loop rest #f (cons (g name) acc))])))
   "\n"))

;; unassigned : -> (listof entry)
(define (unassigned [pairs (load-glyphs)])
  (define named (map cadr pairs))
  (filter (λ (e) (not (memq (entry-name e) named))) registry))

;; glyph-report : -> String   one row per construct, grouped by role
(define (glyph-report [pairs (load-glyphs)])
  (define glyph-of (for/hasheq ([p pairs]) (values (cadr p) (car p))))
  (define rows
    (for/list ([e registry])
      (format "~a  ~a ~a  ~a"
              (~a (hash-ref glyph-of (entry-name e) "··") #:min-width 2)
              (~a (entry-role e) #:min-width 6)
              (~a (entry-name e) #:min-width 11)
              (entry-doc e))))
  (define missing (length (unassigned pairs)))
  (string-append (string-join rows "\n")
                 (format "\n\n~a of ~a constructs have no emoji yet\n" missing (length registry))))
