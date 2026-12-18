#lang racket/base
;; List primitives. Monadic and dyadic forms share a glyph where they are the
;; same idea (zip: monadic = transpose; windows: monadic = adjacent pairs).
(require racket/list racket/match "core.rkt")
(provide g:spans g:near g:in g:sum g:product g:length g:reverse g:sort g:zip g:windows
         g:pick g:take g:drop g:count g:unique g:range g:concat g:id g:find g:box g:turn g:parts g:left g:group g:digits g:undigits g:replace g:flip)

;; spans (v22): sets of integers as inclusive ranges (lo hi).
;; monadic: normalise a list of ranges: drop empty ones (lo > hi), sort, merge overlapping
;; or adjacent ones. dyadic: the intersection of two range sets.
(define (span-norm rs)
  (define sorted (sort (filter (λ (r) (<= (car r) (cadr r))) rs) < #:key car))
  (reverse
   (for/fold ([acc '()]) ([r sorted])
     (match acc
       [(cons (list a b) more) #:when (<= (car r) (+ b 1)) (cons (list a (max b (cadr r))) more)]
       [_ (cons r acc)]))))
(define (span-meet xs ys)
  (let loop ([xs xs] [ys ys] [acc '()])
    (match* (xs ys)
      [((cons (list a b) xr) (cons (list c d) yr))
       (define lo (max a c)) (define hi (min b d))
       (define acc2 (if (<= lo hi) (cons (list lo hi) acc) acc))
       (if (< b d) (loop xr ys acc2) (loop xs yr acc2))]
      [(_ _) (reverse acc)])))
(define g:spans
  (case-lambda [(y) (span-norm y)]
               [(x y) (span-meet (span-norm x) (span-norm y))]))

;; digits: `b digits n` = the base-b digits of the natural number n, most significant first
;; (0 → (0)). Monadic: base 10. Applies to every item of a list.
(define (digits-of b n)
  (if (< n b) (list n) (append (digits-of b (quotient n b)) (list (remainder n b)))))
(define g:digits
  (case-lambda [(y) ((pervade1 (λ (n) (digits-of 10 n))) y)]
               [(b y) ((pervade1 (λ (n) (digits-of b n))) y)]))
;; undigits: `b undigits ds` = the number whose base-b digits are ds (() → 0). Monadic: base 10.
(define (undigits-of b ds) (for/fold ([n 0]) ([d ds]) (+ (* n b) d)))
(define g:undigits (case-lambda [(ds) (undigits-of 10 ds)] [(b ds) (undigits-of b ds)]))
;; replace: `(old new) replace y` = y with every occurrence of old replaced by new, left to
;; right without overlaps. old and new are items, or lists meaning runs of items (a sublist).
(define (as-run v) (if (list? v) v (list v)))
(define (replace-runs old new ys)
  (define k (length old))
  (let loop ([ys ys])
    (cond [(null? ys) '()]
          [(and (positive? k) (>= (length ys) k) (equal? (take ys k) old))
           (append new (loop (drop ys k)))]
          [else (cons (car ys) (loop (cdr ys)))])))
(define g:replace
  (case-lambda [(y) ((dyad-only 'replace) y)]
               [(on ys) (replace-runs (as-run (car on)) (as-run (cadr on)) ys)]))

;; group: `keys group values` = the values collected by key, one list per distinct key, in the
;; order `unique keys` gives (so it lines up with `unique` and `count`). Monadic: y group y.
(define (group-by keys vals)
  (define h (for/fold ([h (hash)]) ([k keys] [v vals]) (hash-update h k (λ (l) (cons v l)) '())))
  (for/list ([k (remove-duplicates keys)]) (reverse (hash-ref h k))))
(define g:group
  (case-lambda [(ys) (group-by ys ys)] [(keys vals) (group-by keys vals)]))

;; turn: a quarter turn clockwise on screen (row down, col right): r + c·i → c − r·i,
;; i.e. multiply by −i. Dyadic: x quarter turns. Pervasive.
(define (turn1 z) (* z -i))
(define g:turn
  (case-lambda [(z) ((pervade1 turn1) z)]
               [(n z) ((pervade2 (λ (k v) (* v (expt -i (modulo k 4))))) n z)]))   ; both sides pervade (v18)

;; flip: monadic: mirror a position, r + c·i → r − c·i (complex conjugate). Pervasive.
(define g:flip
  (case-lambda [(z) ((pervade1 (λ (v) (make-rectangular (real-part v) (- (imag-part v))))) z)]
               [(x y) ((mono-only 'flip) x y)]))

;; parts: monadic: position → (row col) (pervasive over lists of positions).
;; dyadic: x + y·i, the position at row x, column y (pervasive).
(define g:parts
  (case-lambda [(z) ((pervade1 (λ (v) (list (real-part v) (imag-part v)))) z)]
               [(r c) ((pervade2 make-rectangular) r c)]))

;; box: monadic (y), a one-item list; dyadic (x y), a pair.
(define g:box (case-lambda [(y) (list y)] [(x y) (list x y)]))

(define (mono name f) (case-lambda [(x) (f x)] [(x y) ((mono-only name) x y)]))

(define g:sum (mono 'sum (λ (xs) (if (list? xs) (apply + xs) xs))))
(define g:product (mono 'product (λ (xs) (if (list? xs) (apply * xs) xs))))
(define g:length (mono 'length (λ (v) (if (string? v) (string-length v) (length v)))))   ; text too (v16)
(define g:reverse (mono 'reverse reverse))
(define g:id (case-lambda [(x) x] [(x y) y]))
(define g:left (case-lambda [(y) y] [(x y) x]))

;; sort: monadic ascending; dyadic `keys sort xs` orders xs by keys.
(define g:sort
  (case-lambda
    [(xs) (sort xs value<?)]
    [(keys xs) (map cdr (sort (map cons keys xs) value<? #:key car))]))

;; zip: monadic transposes a list of rows; dyadic pairs two lists.
(define g:zip
  (case-lambda
    [(rows) (if (null? rows) '() (apply map list rows))]
    [(xs ys) (map2-short list xs ys)]))

;; windows : n windows xs = every run of n consecutive items; monadic n = 2.
(define (windows n xs)
  (let loop ([xs xs] [acc '()])
    (if (< (length xs) n)
        (reverse acc)
        (loop (cdr xs) (cons (take xs n) acc)))))
(define g:windows (case-lambda [(xs) (windows 2 xs)] [(n xs) (windows n xs)]))

;; pick: `i pick xs` = item i (0-based, negative from the end; pervades over i).
;; Monadic: first item.
(define (pick1 xs i) (list-ref xs (if (negative? i) (+ (length xs) i) i)))
(define g:pick
  (case-lambda
    [(xs) (if (string? xs) (string-ref xs 0) (car xs))]
    [(i xs)
     (if (string? xs)                         ; text: picking characters gives text (v16)
         (let ([r (g:pick i (string->list xs))])
           (if (and (list? r) (andmap char? r)) (list->string r) r))
         ((pervade1 (λ (j) (pick1 xs j))) i))]))

;; take / drop: n items from the front (negative n: from the back). Counts larger than
;; the list are clamped: taking too many gives the whole list, dropping too many gives ().
(define (take* n xs)
  (define k (min (abs n) (length xs)))
  (if (negative? n) (take-right xs k) (take xs k)))
(define (drop* n xs)
  (define k (min (abs n) (length xs)))
  (if (negative? n) (drop-right xs k) (drop xs k)))
(define g:take (case-lambda [(xs) (car xs)] [(n xs) (take* n xs)]))
(define g:drop (case-lambda [(xs) (cdr xs)] [(n xs) (drop* n xs)]))

;; count: `x count xs` = how often x occurs in xs (pervades over x).
;; Monadic: occurrence counts lined up with `unique` (first-seen order), so
;; `count also unique` gives (counts items) and `sort spread` orders by frequency.
(define (occurrences xs) (for/fold ([h (hash)]) ([x xs]) (hash-update h x add1 0)))
(define g:count
  (case-lambda
    [(xs) (let ([h (occurrences xs)]) (map (λ (k) (hash-ref h k)) (remove-duplicates xs)))]
    [(x xs) (let ([h (occurrences xs)])
              (if (list? x) (map (λ (k) (hash-ref h k 0)) x) (hash-ref h x 0)))]))

;; unique: monadic dedupe; dyadic `x unique ys` = 1 if x is a member of ys.
(define g:unique
  (case-lambda
    [(xs) (remove-duplicates xs)]
    [(x ys) (bool (member x ys))]))

;; range: monadic 0..n-1; dyadic a..b inclusive (counts down if a > b).
(define g:range
  (case-lambda
    [(n) (range n)]
    [(a b) (if (<= a b) (range a (add1 b)) (range a (sub1 b) -1))]))

;; concat: dyadic appends (atoms are wrapped); monadic flattens one level.
(define (as-list x) (if (list? x) x (list x)))
(define g:concat
  (case-lambda
    [(xss) (if (and (pair? xss) (andmap (λ (v) (or (char? v) (string? v))) xss))
               (apply string-append (map (λ (v) (if (char? v) (string v) v)) xss))   ; text joins into text
               (append-map as-list xss))]
    [(x y) (if (and (string? x) (string? y)) (string-append x y) (append (as-list x) (as-list y)))]))

;; near: the 4-neighbourhood of every cell of a grid (a list of rows), in the order
;; up, right, down, left. Dyadic `x near g`: cells outside the grid are x. Monadic: cells
;; outside are left out, so border cells have fewer than 4 neighbours. (v17)
(define (near-grid fill? fill g)
  (define rows (list->vector (map list->vector g)))
  (define h (vector-length rows))
  (define (cell r c)
    (if (and (< -1 r h) (< -1 c (vector-length (vector-ref rows r))))
        (list (vector-ref (vector-ref rows r) c))
        (if fill? (list fill) '())))
  (for/list ([r h])
    (for/list ([c (vector-length (vector-ref rows r))])
      (append (cell (- r 1) c) (cell r (+ c 1)) (cell (+ r 1) c) (cell r (- c 1))))))
(define g:near
  (case-lambda
    [(g) (near-grid #f #f g)]
    [(x g) (near-grid #t x g)]))

;; in: `x in y` = 1 if x is an item of the list y (or a character of the text y), else 0.
;; Whole values are compared: x is not taken apart. (v17)
(define g:in
  (case-lambda
    [(x y) (if (member x (if (string? y) (string->list y) y)) 1 0)]
    [(y) ((dyad-only 'in) y)]))

;; find: `x find y` = index of y in the list x (0-based; length of x if absent),
;; pervading over y. Monadic: the indices of the truthy items of y.
(define (index-in xs)
  (define h (for/fold ([h (hash)]) ([x xs] [i (in-naturals)]) (if (hash-has-key? h x) h (hash-set h x i))))
  (define n (length xs))
  (λ (v) (hash-ref h v n)))
(define g:find
  (case-lambda
    [(ys) (if (and (pair? ys) (andmap list? ys))
              ;; a grid: positions row + col·i of its truthy cells
              (for*/list ([(row r) (in-parallel ys (in-naturals))] [(v c) (in-parallel row (in-naturals))] #:when (truthy? v))
                (make-rectangular r c))
              (for/list ([y ys] [i (in-naturals)] #:when (truthy? y)) i))]
    [(xs y) (let ([look (index-in xs)])
              (let go ([v y]) (if (list? v) (map go v) (look v))))]))
