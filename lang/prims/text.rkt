#lang racket/base
;; Parsing primitives: turn puzzle input text into data. All pervade over
;; lists, so `ints lines` gives one list of integers per line.
(require racket/string racket/list "core.rkt")
(provide g:lines g:paragraphs g:ints g:chars g:grid g:words g:code)

(define (text-fn name f)
  (define (go x)
    (cond [(string? x) (f x)]
          [(list? x) (map go x)]
          [else (error 'grinch "~a wants text, got ~e" name x)]))
  (case-lambda [(x) (go x)] [(x y) ((mono-only name) x y)]))

;; strip-end : String -> String   (drop trailing newlines)
(define (strip-end s) (string-trim s #px"[\r\n]+" #:left? #f))

(define g:lines
  (text-fn 'lines (λ (s) (string-split (strip-end s) #px"\r?\n" #:trim? #f))))

(define g:paragraphs
  (text-fn 'paragraphs (λ (s) (string-split (strip-end s) #px"(?:\r?\n){2,}" #:trim? #f))))   ; any run of blank lines (v23)

(define g:ints
  (text-fn 'ints (λ (s) (map string->number (regexp-match* #px"-?\\d+" s)))))

(define g:chars (text-fn 'chars (λ (s) (string->list (strip-end s)))))

(define g:grid
  (text-fn 'grid (λ (s) (map string->list (string-split (strip-end s) #px"\r?\n" #:trim? #f)))))

(define g:words (text-fn 'words string-split))

;; code: character ↔ Unicode code point, pervasive. On a string: its code points.
(define (code1 v)
  (cond [(char? v) (char->integer v)]
        [(exact-nonnegative-integer? v) (integer->char v)]
        [(string? v) (map char->integer (string->list v))]
        [else (error 'grinch "code wants a character or number, got ~e" v)]))
(define g:code
  (case-lambda [(x) ((pervade1 code1) x)] [(x y) ((mono-only 'code) x y)]))
