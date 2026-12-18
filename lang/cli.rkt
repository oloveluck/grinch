#lang racket/base
;; grinch command line:
;;   run DAY [INPUT]   compile and run (default input: inputs/dayNN.txt)
;;   example DAY       run every examples/dayNN*.txt, check examples/answers.rktd
;;   run-file SOLUTION INPUT   run any program file on any input (used by the solver arena)
;;   check             every solved day: examples and real input vs. accepted answers
;;   verify            build every day's native binary and check it against the accepted answers
;;   stats             per day: program size in glyphs, example status, run time
;;   build DAY         compile to a native binary bin/dayNN
;;   spell DAY         show a .grinch solution in abstract names
;;   unspell DAY       write solutions/dayNN.grinch from solutions/dayNN.spelled
;;   reglyph OLD-TABLE  rewrite every saved .grinch from an old glyphs.rktd to the current one
;;   glyphs            list every construct and its emoji
;;   spec              regenerate SPEC.md, the only language document a solver sees
(require racket/match racket/file racket/system racket/format racket/port racket/string
         "days.rkt" "spell.rkt" "spec.rkt" "runtime.rkt" "compile.rkt"
         (only-in "lexer.rkt" glyph-table load-glyphs))

(define (print-results parts in)
  (for ([r (run-parts parts in)] [i (in-naturals 1)])
    (printf "part ~a: ~a   (~a ms)\n" i (show (car r)) (cdr r))))

(define (cmd-run-file sol in)
  (define mod (make-temporary-file "grinch~a.rkt"))
  (write-module! (string->path sol) mod)
  (print-results (module-parts mod) in))

(define (cmd-run d [input #f])
  (define in (or input (real-input d)))
  (unless (file-exists? in) (raise-user-error 'grinch "no input file ~a" in))
  (print-results (parts-of d) in))

;; report : Day -> Boolean   prints example results, #f if any is wrong
(define (report d)
  (when (null? (example-files d)) (raise-user-error 'grinch "no examples/~a*.txt" (day-tag d)))
  (for/and ([row (check-day d)])
    (match-define (list stem part got want) row)
    (cond [(not want)                         ; e.g. a part 2 the example never states
           (printf "~a part ~a: no expected answer, skipped\n" stem part) #t]
          [(equal? got want) (printf "~a part ~a: ~a ok\n" stem part got) #t]
          [else (printf "~a part ~a: ~a WRONG (want ~a)\n" stem part got want) #f])))

(define (cmd-check)
  (define ok (for/and ([d (solved-days)]) (report d)))
  (unless ok (exit 1)))

(define (cmd-stats)
  (printf "day  glyphs  real-input ms\n")
  (for ([d (solved-days)])
    (define in (real-input d))
    (define ms (if (file-exists? in)
                   (apply + (map cdr (run-parts (parts-of d) in)))
                   "-"))
    (printf "~a  ~a  ~a\n" (~a d #:min-width 3) (~a (glyph-count d) #:min-width 6) ms)))

(define (build! d)
  (define mod (compile-day d))
  (define exe (at "bin" (day-tag d)))
  (make-parent-directory* exe)
  (unless (system* (find-executable-path "raco") "exe" "-o" (path->string exe) (path->string mod))
    (raise-user-error 'grinch "raco exe failed for ~a" (day-tag d)))
  exe)

(define (cmd-build d) (printf "built ~a\n" (build! d)))

;; cmd-verify : -> Void   every day with a real input and accepted answers: build its binary,
;; run it as a separate process, and compare each printed part with the accepted answer.
(define (cmd-verify)
  (define ok
    (for/and ([d (solved-days)]
              #:when (and (file-exists? (real-input d)) (accepted d)))
      (define exe (build! d))
      (define out (with-output-to-string
                    (λ () (system* exe (path->string (real-input d))))))
      (define got (for/list ([m (regexp-match* #px"(?m:^part \\d+: (.*)$)" out #:match-select cadr)]) m))
      (define want (map show (accepted d)))
      (define good? (equal? got want))
      (printf "~a binary: ~a ~a\n" (day-tag d) (string-join got " | ")
              (if good? "ok" (format "WRONG (want ~a)" (string-join want " | "))))
      good?))
  (unless ok (exit 1)))

;; cmd-unspell : Day -> Void   reference/dayNN.spelled → reference/dayNN.grinch
(define (cmd-unspell d)
  (define src (at "reference" (string-append (day-tag d) ".spelled")))
  (define out (at "reference" (string-append (day-tag d) ".grinch")))
  (with-output-to-file out #:exists 'truncate (λ () (displayln (unspell (file->string src)))))
  (printf "wrote ~a\n" out))

;; cmd-reglyph : Path -> Void   old emoji → construct names → current emoji
(define (cmd-reglyph old-table)
  (define old (glyph-table (load-glyphs old-table)))
  (for* ([dir '("solutions" "reference" "experiment/attempts")]
         #:when (directory-exists? (at dir))
         [f (directory-list (at dir) #:build? #t)]
         #:when (regexp-match? #rx"[.]grinch$" (path->string f)))
    (define new-src (unspell (spell (file->string f) old)))
    (with-output-to-file f #:exists 'truncate (λ () (displayln new-src)))
    (printf "rewrote ~a\n" f)))

(module+ main
  (match (vector->list (current-command-line-arguments))
    [(list "run" d) (cmd-run d)]
    [(list "run" d in) (cmd-run d in)]
    [(list "run-file" sol in) (cmd-run-file sol in)]
    [(list "example" d) (unless (report d) (exit 1))]
    [(list "check") (cmd-check)]
    [(list "verify") (cmd-verify)]
    [(list "stats") (cmd-stats)]
    [(list "build" d) (cmd-build d)]
    [(list "spell" d) (displayln (spell (file->string (solution-path d))))]
    [(list "unspell" d) (cmd-unspell d)]
    [(list "reglyph" old) (cmd-reglyph old)]
    [(list "glyphs") (display (glyph-report))]
    [(list "spec") (with-output-to-file (at "SPEC.md") #:exists 'truncate (λ () (display (spec-markdown))))
                   (printf "wrote ~a\n" (at "SPEC.md"))]
    [_ (raise-user-error 'grinch "usage: run DAY [INPUT] | example DAY | check | verify | stats | build DAY | spell DAY | unspell DAY | reglyph OLD-TABLE | glyphs | spec")]))
