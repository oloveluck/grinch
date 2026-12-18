#lang racket/base
;; Tokens → AST.
;;
;;   program := line*                     blank lines ignored
;;   line    := slot is pipe | pipe       first two pipes are part 1 and part 2
;;   pipe    := item+                     composed right to left: f g h = f∘g∘h
;;   item    := number* term              numbers before a term fix its left argument;
;;                                        two or more numbers form a list literal
;;   term    := atom (mod1 | mod2 operand)*   applied left to right
;;   operand := atom mod1* | number           a right operand keeps its own 1-modifiers (v4)
;;   atom    := fn | slot | open pipe close
(require racket/match racket/list "registry.rkt" "lexer.rkt")
(provide (struct-out prim) (struct-out ref) (struct-out lit) (struct-out m1)
         (struct-out m2) (struct-out section) (struct-out pipe)
         (struct-out def) (struct-out program) (struct-out fan)
         parse-program)

(struct prim (name) #:transparent)          ; a primitive function
(struct ref (name) #:transparent)           ; a slot (helper) reference
(struct lit (n) #:transparent)              ; a number
(struct m1 (name f) #:transparent)          ; f mod1
(struct m2 (name f g) #:transparent)        ; f mod2 g
(struct section (n f) #:transparent)        ; n f   (n: number or list of numbers)
(struct pipe (items) #:transparent)         ; f g h
(struct fan (branches) #:transparent)       ; ( f alt g alt h )
(struct def (name body) #:transparent)      ; slot is pipe
(struct program (defs parts) #:transparent) ; defs, part pipes

(define (fail t fmt . args)
  (if t
      (error 'grinch "line ~a col ~a: ~a" (tok-line t) (tok-col t) (apply format fmt args))
      (error 'grinch "~a" (apply format fmt args))))

(define (role t)
  (let ([n (tok-name t)]) (if (or (exact-integer? n) (string? n)) 'number (role-of n))))
(define (peek-role ts) (if (null? ts) 'end (role (car ts))))

;; parse-program : (listof (listof tok)) -> program
(define (parse-program lines)
  (define parsed
    (for/list ([ts lines] #:unless (null? ts))
      (match ts
        [(list* s (tok 'is _ _) body)
         #:when (eq? (role s) 'slot)
         (def (tok-name s) (parse-line body s))]
        [_ (parse-line ts (car ts))])))
  (define parts (filter pipe? parsed))
  (when (> (length parts) 2)
    (fail #f "a program has at most two parts, found ~a" (length parts)))
  (program (filter def? parsed) parts))

;; parse-line : (listof tok) tok -> pipe
(define (parse-line ts at)
  (when (null? ts) (fail at "empty definition"))
  (define-values (p rest) (parse-pipe ts))
  (unless (null? rest) (fail (car rest) "unexpected ~a" (tok-name (car rest))))
  p)

;; parse-pipe : (listof tok) -> (values pipe (listof tok))   stops at close/end
(define (parse-pipe ts)
  (let loop ([ts ts] [items '()])
    (case (peek-role ts)
      [(end close alt)
       (when (null? items) (fail (and (pair? ts) (car ts)) "empty group"))
       (values (pipe (reverse items)) ts)]
      [else (define-values (it rest) (parse-item ts))
            (loop rest (cons it items))])))

(define (parse-item ts)
  (case (peek-role ts)
    [(number)
     (define-values (nums rest) (splitf-at ts (λ (t) (eq? (role t) 'number))))
     (define n (if (= 1 (length nums)) (tok-name (car nums)) (map tok-name nums)))
     (when (memq (peek-role rest) '(end close))
       (fail (last nums) "the constant ~a needs a function after it" n))
     (define-values (t rest2) (parse-term rest))
     (values (section n t) rest2)]
    [else (parse-term ts)]))

(define (parse-term ts)
  (define-values (a rest) (parse-atom ts))
  (let loop ([t a] [ts rest])
    (case (peek-role ts)
      [(mod1) (loop (m1 (tok-name (car ts)) t) (cdr ts))]
      [(mod2)
       (define m (car ts))
       (define-values (g rest2)
         (if (eq? (peek-role (cdr ts)) 'number)
             (values (lit (tok-name (cadr ts))) (cddr ts))
             (parse-operand (cdr ts) m)))
       (loop (m2 (tok-name m) t g) rest2)]
      [else (values t ts)])))

;; parse-operand : the right operand of a 2-modifier: an atom with its own 1-modifiers.
;; A bracketed operand is already complete: 1-modifiers after it apply to the whole term (v14).
(define (parse-operand ts after)
  (define bracketed? (and (pair? ts) (eq? (role (car ts)) 'open)))
  (define-values (a rest) (parse-atom ts after))
  (if bracketed?
      (values a rest)
      (let loop ([t a] [ts rest])
        (if (eq? (peek-role ts) 'mod1)
            (loop (m1 (tok-name (car ts)) t) (cdr ts))
            (values t ts)))))

(define (parse-atom ts [after #f])
  (when (null? ts) (fail after "missing operand at end of line"))
  (define t (car ts))
  (case (role t)
    [(fn) (values (prim (tok-name t)) (cdr ts))]
    [(slot) (values (ref (tok-name t)) (cdr ts))]
    [(open)
     ;; a group: one pipe, or several separated by `alt` (a fan of branches)
     (let loop ([ts (cdr ts)] [branches '()])
       (define-values (p rest) (parse-pipe ts))
       (case (peek-role rest)
         [(alt) (loop (cdr rest) (cons p branches))]
         [(close) (values (if (null? branches) p (fan (reverse (cons p branches)))) (cdr rest))]
         [else (fail t "group is never closed")]))]
    [else (fail t "expected a function, got ~a (~a)" (tok-name t) (role t))]))
