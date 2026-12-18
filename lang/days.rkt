#lang racket/base
;; Finding, compiling and checking a day's solution. Shared by the CLI and tests.
(require racket/file racket/path racket/list racket/runtime-path
         "compile.rkt" "lexer.rkt" "runtime.rkt")
(provide root at day-tag solution-path compile-day parts-of run-parts
         example-files answers check-day glyph-count solved-days)

(define-runtime-path root "..")
(define (at . parts) (simplify-path (apply build-path root parts)))

;; day-tag : (U String Natural) -> String   "1" → "day01"
(define (day-tag d)
  (define n (if (string? d) (string->number d) d))
  (format "day~a~a" (if (< n 10) "0" "") n))

;; solution-path : Day -> Path
;; solutions/dayNN.grinch is the solver's accepted program; reference/dayNN.spelled
;; is the designer's reference, used only until a solver solution exists.
(define (solution-path d)
  (define candidates
    (list (at "solutions" (string-append (day-tag d) ".grinch"))
          (at "reference" (string-append (day-tag d) ".spelled"))
          (at "reference" (string-append (day-tag d) ".grinch"))))
  (or (findf file-exists? candidates)
      (raise-user-error 'grinch "no solution for ~a" (day-tag d))))

;; compile-day : Day -> Path   writes build/dayNN.rkt
(define (compile-day d)
  (define out (at "build" (string-append (day-tag d) ".rkt")))
  (write-module! (solution-path d) out)
  out)

;; parts-of : Day -> (listof (String -> Value))
(define (parts-of d)
  (define mod (compile-day d))
  (filter values (for/list ([p '(part1 part2)]) (dynamic-require mod p (λ () #f)))))

;; run-parts : (listof Fn) Path -> (listof (cons Value Milliseconds))
(define (run-parts parts input-path)
  (define input (file->string input-path))
  (for/list ([p parts])
    ;; an error in one part is reported as that part's result; the other part still runs
    (define-values (rs cpu real gc)
      (with-handlers ([exn:fail? (λ (e) (values (list (string-append "ERROR " (explain-error e))) 0 0 0))])
        (time-apply p (list input))))
    (cons (car rs) real)))

;; answers : -> (listof (list Stem Answer ...))
(define (answers)
  (define f (at "examples" "answers.rktd"))
  (if (file-exists? f) (call-with-input-file f read) '()))

;; example-files : Day -> (listof Path)   examples/dayNN.txt, dayNNb.txt, …
(define (example-files d)
  (define rx (pregexp (format "^~a[a-z]?[.]txt$" (day-tag d))))
  (sort (for/list ([f (directory-list (at "examples") #:build? #t)]
                   #:when (regexp-match? rx (path->string (file-name-from-path f))))
          f)
        path<?))

;; submitted : -> (listof (list Day Answer ...))   accepted answers on the real inputs
(define (submitted)
  (define f (at "answers" "submitted.rktd"))
  (if (file-exists? f) (call-with-input-file f read) '()))

;; check-day : Day -> (listof (list Label Part Got Want/#f))
;; Every example with its known answers, plus the real input (when present
;; locally) against the answers accepted by adventofcode.com.
(define (check-day d)
  (define parts (parts-of d))
  (define known (answers))
  (define real-in (at "inputs" (string-append (day-tag d) ".txt")))
  (define real-want (cond [(assoc (day-tag d) (submitted)) => cdr] [else '()]))
  (define cases
    (append
     (for/list ([f (example-files d)])
       (define stem (path->string (path-replace-extension (file-name-from-path f) #"")))
       (list stem f (cond [(assoc stem known) => cdr] [else '()])))
     (if (file-exists? real-in)
         (list (list (string-append (day-tag d) " real input") real-in real-want))
         '())))
  (append*
   (for/list ([c cases])
     (define-values (label f expected) (apply values c))
     (for/list ([r (run-parts parts f)] [i (in-naturals)])
       (list label (add1 i) (show (car r))
             (and (< i (length expected)) (list-ref expected i)
                  (show (list-ref expected i))))))))

;; glyph-count : Day -> Natural   tokens in the solution (a number counts per digit)
(define (glyph-count d)
  (define path (solution-path d))
  (define src (file->string path))
  (define lines (if (regexp-match? #rx"[.]spelled$" (path->string path)) (lex-spelled src) (lex-emoji src)))
  (for*/sum ([line lines] [t line])
    (define n (tok-name t))
    (if (exact-integer? n) (string-length (number->string n)) 1)))

;; solved-days : -> (listof Natural)
(define (solved-days)
  (sort (remove-duplicates
         (for*/list ([dir '("solutions" "reference")]
                    #:when (directory-exists? (at dir))
                    [f (directory-list (at dir))]
                     [m (in-value (regexp-match #px"^day(\\d+)[.](grinch|spelled)$" (path->string f)))]
                     #:when m)
           (string->number (cadr m))))
        <))
