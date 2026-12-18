#lang racket/base
;; Source text → lines of tokens. Two front ends share one token type:
;;   - emoji source (.grinch): grapheme clusters looked up in glyphs.rktd
;;   - spelled source (.spelled): abstract names, decimal numbers, ( and )
(require racket/list racket/string racket/match racket/runtime-path "registry.rkt")
(provide (struct-out tok) lex-emoji lex-spelled
         load-glyphs glyphs-path normalize-glyph glyph-table)

;; A tok is (tok name line col): name is a registry Symbol, an exact Natural (a number
;; constant) or a String (a text constant, written with regional-indicator letters 🇦…🇿).
(struct tok (name line col) #:transparent)

(define-runtime-path glyphs-path "glyphs.rktd")

;; normalize-glyph : String -> String   (drop emoji variation selector U+FE0F)
(define (normalize-glyph s) (string-replace s "️" ""))

;; load-glyphs : -> (listof (list String Symbol))
;; glyphs.rktd holds a list of ("emoji" name) pairs; checks they are one-to-one.
(define (load-glyphs [path glyphs-path])
  (define pairs (call-with-input-file path read))
  (for ([p pairs])
    (match p
      [(list (? string?) (? symbol? n))
       (unless (known-name? n) (error 'glyphs "~a: unknown construct ~a" path n))]
      [_ (error 'glyphs "~a: bad entry ~e (want (\"emoji\" name))" path p)]))
  (check-dups 'glyph (map (λ (p) (normalize-glyph (car p))) pairs))
  (check-dups 'name (map cadr pairs))
  pairs)

(define (check-dups what xs)
  (define d (check-duplicates xs))
  (when d (error 'glyphs "~a used twice in glyphs.rktd: ~a" what d)))

;; glyph-table : -> (Hash String Symbol)   normalized emoji → name
(define (glyph-table [pairs (load-glyphs)])
  (for/hash ([p pairs]) (values (normalize-glyph (car p)) (cadr p))))

;; graphemes : String -> (listof String)
(define (graphemes s)
  (let loop ([i 0] [acc '()])
    (if (>= i (string-length s))
        (reverse acc)
        (let ([n (string-grapheme-span s i)])
          (loop (+ i n) (cons (substring s i (+ i n)) acc))))))

;; strip-notes : (listof tok) -> (listof tok)
(define (strip-notes toks)
  (takef toks (λ (t) (not (eq? (tok-name t) 'note)))))

;; lex-emoji : String [Hash] -> (listof (listof tok))
(define (lex-emoji src [table (glyph-table)])
  (for/list ([line (string-split src #px"\r?\n" #:trim? #f)]
             [ln (in-naturals 1)])
    (define raw
      (let loop ([gs (graphemes line)] [col 1] [acc '()])
        (match gs
          ['() (reverse acc)]
          [(cons g rest)
           (cond
             ;; a comment: everything after it, emoji or not, is ignored
             [(eq? (hash-ref table (normalize-glyph g) #f) 'note) (reverse acc)]
             [(andmap char-whitespace? (string->list g)) (loop rest (add1 col) (cons 'space acc))]
             [(regional-letters g)
              => (λ (s) (loop rest (add1 col) (cons (tok s ln col) acc)))]
             [(hash-ref table (normalize-glyph g) #f)
              => (λ (name) (loop rest (add1 col) (cons (tok name ln col) acc)))]
             [else (error 'grinch "line ~a col ~a: unknown glyph ~a (U+~a)" ln col g
                          (string-upcase (number->string (char->integer (string-ref g 0)) 16)))])])))
    (strip-notes (join-digits raw))))

;; regional-letters : String -> (U String #f)   🇸🇭 → "SH" (a grapheme of regional indicators)
(define (regional-letters g)
  (define cs (string->list g))
  (and (pair? cs)
       (andmap (λ (c) (<= #x1F1E6 (char->integer c) #x1F1FF)) cs)
       (list->string (for/list ([c cs]) (integer->char (+ 65 (- (char->integer c) #x1F1E6)))))))

;; join-digits : (listof (U tok 'space)) -> (listof tok)
;; Directly adjacent digit glyphs form one number; spaces separate numbers.
(define (join-digits items)
  (let loop ([items items] [acc '()])
    (match items
      ['() (reverse acc)]
      [(cons 'space rest) (loop rest acc)]
      [(cons (tok (? string?) ln col) _)
       ;; directly adjacent letters form one text constant
       (define-values (ls rest) (splitf-at items (λ (t) (and (tok? t) (string? (tok-name t))))))
       (loop rest (cons (tok (apply string-append (map tok-name ls)) ln col) acc))]
      [(cons (tok name ln col) rest)                ; minus sign directly before digits (v21)
       #:when (eq? (role-of name) 'minus)
       (match rest
         [(cons (tok d _ _) _)
          #:when (eq? (role-of d) 'digit)
          (match (loop rest '())
            [(cons (tok (? exact-integer? n) _ _) more)
             (loop '() (append (reverse more) (list (tok (- n) ln col)) acc))])]
         [_ (error 'grinch "line ~a col ~a: a minus sign must be directly followed by digits" ln col)])]
      [(cons (tok name ln col) _)
       #:when (eq? (role-of name) 'digit)
       (define-values (ds rest)
         (splitf-at items (λ (t) (and (tok? t) (eq? (role-of (tok-name t)) 'digit)))))
       (define n (for/fold ([n 0]) ([d ds]) (+ (* 10 n) (digit-value (tok-name d)))))
       (loop rest (cons (tok n ln col) acc))]
      [(cons t rest) (loop rest (cons t acc))])))

;; lex-spelled : String -> (listof (listof tok))
(define (lex-spelled src)
  (for/list ([line (string-split src #px"\r?\n" #:trim? #f)]
             [ln (in-naturals 1)])
    (define words (regexp-match-positions* #px"[()]|[^\\s()]+" (car (string-split (string-append line " ") "#" #:trim? #f))))
    (strip-notes
     (for/list ([pos words])
       (define w (substring line (car pos) (cdr pos)))
       (define col (add1 (car pos)))
       (cond [(string->number w) => (λ (n) (tok n ln col))]
             [(regexp-match #px"^\"([A-Z]+)\"$" w) => (λ (m) (tok (cadr m) ln col))]
             [(equal? w "(") (tok 'open ln col)]
             [(equal? w ")") (tok 'close ln col)]
             [(known-name? (string->symbol w)) (tok (string->symbol w) ln col)]
             [else (error 'grinch "line ~a col ~a: unknown name ~a" ln col w)])))))
