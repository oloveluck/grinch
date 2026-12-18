#lang racket/base
;; Maps and graphs. A map is an immutable hash from keys to values; a graph is the map
;; node → sorted list of its neighbours. Either is a single value (not a list), so `each` and
;; pervasion treat it as an atom.
(require racket/list data/heap "core.rkt")
(provide g:graph g:nodes g:at g:dict g:bfs g:comps g:lattice g:assign g:cheapest)

;; cheapest (v23): `edges cheapest starts` = Dijkstra. edges: a list of (from to weight)
;; triples, directed, weights >= 0; starts: a list of (node distance) pairs. Result: the map
;; from every reachable node to its least total distance. The adjacency built from an edge
;; list is cached on that list (by identity), so many searches over one list share it.
(define adjacency-cache (make-weak-hasheq))
(define (adjacency edges)
  (hash-ref! adjacency-cache edges
             (λ () (for/fold ([adj (hash)]) ([e (in-list (reverse edges))])
                     (match-edge e)
                     (hash-update adj (car e) (λ (l) (cons (cons (cadr e) (caddr e)) l)) '())))))
(define (match-edge e)
  (unless (and (list? e) (= 3 (length e)) (real? (caddr e)) (>= (caddr e) 0))
    (error 'grinch "cheapest: each edge must be a (from to weight) triple with weight >= 0, got ~a" e)))
(define (g:cheapest edges starts)
  (define adj (adjacency edges))
  (define dist (make-hash))
  (define hp (make-heap (λ (a b) (<= (car a) (car b)))))
  (define (relax! n d) (when (< d (hash-ref dist n +inf.0)) (hash-set! dist n d) (heap-add! hp (cons d n))))
  (for ([s starts])
    (unless (and (list? s) (= 2 (length s)))
      (error 'grinch "cheapest: each start must be a (node distance) pair, got ~a" s))
    (relax! (car s) (cadr s)))
  (let loop ()
    (when (positive? (heap-count hp))
      (define top (heap-min hp))
      (heap-remove-min! hp)
      (when (= (car top) (hash-ref dist (cdr top)))
        (for ([e (in-list (hash-ref adj (cdr top) '()))])
          (relax! (car e) (+ (car top) (cdr e)))))
      (loop)))
  (for/hash ([(k v) dist]) (values k v)))

;; dict: monadic: a list of (key value) pairs → map (a later pair replaces an earlier one).
;; dyadic: keys x, values y (paired up to the shorter list).
(define g:dict
  (case-lambda [(pairs) (for/hash ([p pairs]) (values (car p) (cadr p)))]
               [(ks vs) (for/hash ([k ks] [v vs]) (values k v))]))

;; graph: rows (node n1 n2 …) → undirected graph: node is linked to each n_k and back.
;; A two-item row is one edge. Dyadic `1 graph rows`: directed (node → n_k only).
(define (add-edge g a b) (hash-update g a (λ (ns) (cons b ns)) '()))
(define (build rows directed?)
  (define g
    (for*/fold ([g (hash)]) ([row rows] [b (cdr row)])
      (define g1 (add-edge (hash-update g b values '()) (car row) b))
      (if directed? g1 (add-edge g1 b (car row)))))
  (define g* (for/fold ([g g]) ([row rows]) (hash-update g (car row) values '())))
  (for/hash ([(k ns) g*]) (values k (sort (remove-duplicates ns) value<?))))
(define g:graph
  (case-lambda [(rows) (build rows #f)]
               [(d rows) (build rows (truthy? d))]))

;; nodes: the keys of a map (the nodes of a graph), sorted. Per-node results (bfs) align with it.
(define (nodes-of g) (sort (hash-keys g) value<?))
(define (g:nodes g) (nodes-of g))

;; at: `m at k` = the value at key k in the map m (a graph: k's neighbours), or the empty
;; list if k is not a key; applies to each item of a list of keys.
;; Monadic: the value at every key, aligned with `nodes`.
(define (need-map who g)                       ; a readable error instead of hash-ref's (v20)
  (unless (hash? g)
    (error 'grinch "~a: the left argument must be a map (from dict, graph, lattice or comps), got ~a"
           who (if (list? g) "a list" g))))
(define g:at
  (case-lambda [(g) (need-map 'at g) (map (λ (n) (hash-ref g n '())) (nodes-of g))]
               [(g ns) (need-map 'at g) ((pervade1 (λ (n) (hash-ref g n '()))) ns)]))

;; bfs: `g bfs s` = breadth-first distance from s (or from the nearest of a list of sources)
;; to every node, aligned with `nodes g`; -1 where unreachable.
(define (distances g sources)
  (let loop ([dist (for/hash ([s sources]) (values s 0))] [frontier sources] [d 0])
    (define nxt
      (remove-duplicates
       (for*/list ([u frontier] [v (hash-ref g u '())] #:unless (hash-has-key? dist v)) v)))
    (if (null? nxt)
        (map (λ (n) (hash-ref dist n -1)) (nodes-of g))
        (loop (for/fold ([dist dist]) ([v nxt]) (hash-set dist v (add1 d))) nxt (add1 d)))))
;; lattice: the graph of a grid's truthy cells: nodes are their positions r + c·i, linked
;; to the truthy cells directly above, below, left and right. (v19)
(define (g:lattice-of g)
  (define open
    (for*/hash ([(row r) (in-indexed g)] [(v c) (in-indexed row)] #:when (truthy? v))
      (values (make-rectangular r c) #t)))
  (for/hash ([p (in-hash-keys open)])
    (values p (sort (for/list ([d '(-1 0+i 1 0-i)] #:when (hash-has-key? open (+ p d))) (+ p d))
                    value<?))))
(define g:lattice
  (case-lambda [(g) (g:lattice-of g)]
               [(x g) ((mono-only 'lattice) x g)]))

;; assign: the least total cost of matching every row of the cost matrix y to a different
;; column (or, with more rows than columns, every column to a different row). Hungarian
;; method with potentials, O(n²m); the arrays are local scratch, the function is pure. (v19)
(define (hungarian a)                           ; a: n rows ≤ m columns, list of lists
  (define n (length a))
  (define m (length (car a)))
  (define cost (for/vector ([row a]) (list->vector row)))
  (define u (make-vector (+ n 1) 0))
  (define v (make-vector (+ m 1) 0))
  (define p (make-vector (+ m 1) 0))            ; p[j]: row matched to column j (1-based)
  (define way (make-vector (+ m 1) 0))
  (for ([i (in-range 1 (+ n 1))])
    (vector-set! p 0 i)
    (define minv (make-vector (+ m 1) +inf.0))
    (define used (make-vector (+ m 1) #f))
    (let loop ([j0 0])
      (vector-set! used j0 #t)
      (define i0 (vector-ref p j0))
      (define-values (delta j1)
        (for/fold ([delta +inf.0] [j1 #f]) ([j (in-range 1 (+ m 1))] #:unless (vector-ref used j))
          (define cur (- (vector-ref (vector-ref cost (- i0 1)) (- j 1)) (vector-ref u i0) (vector-ref v j)))
          (when (< cur (vector-ref minv j)) (vector-set! minv j cur) (vector-set! way j j0))
          (if (< (vector-ref minv j) delta) (values (vector-ref minv j) j) (values delta j1))))
      (for ([j (in-range 0 (+ m 1))])
        (if (vector-ref used j)
            (begin (vector-set! u (vector-ref p j) (+ (vector-ref u (vector-ref p j)) delta))
                   (vector-set! v j (- (vector-ref v j) delta)))
            (vector-set! minv j (- (vector-ref minv j) delta))))
      (if (zero? (vector-ref p j1))
          (let back ([j1 j1])                     ; augment along the alternating path
            (define j0 (vector-ref way j1))
            (vector-set! p j1 (vector-ref p j0))
            (unless (zero? j0) (back j0)))
          (loop j1))))
  (for/sum ([j (in-range 1 (+ m 1))] #:unless (zero? (vector-ref p j)))
    (vector-ref (vector-ref cost (- (vector-ref p j) 1)) (- j 1))))
(define g:assign
  (case-lambda
    [(y) (cond [(or (null? y) (null? (car y))) 0]
               [(<= (length y) (length (car y))) (hungarian y)]
               [else (hungarian (apply map list y))])]
    [(x y) ((mono-only 'assign) x y)]))

;; comps: the connected components of a graph (or of any map whose values are lists of
;; nodes), with links taken as undirected. Result: a map node → component number, numbered
;; 0, 1, … in the order their first node appears among the sorted nodes. (v18)
(define (g:comps-of m)
  (define adj                                   ; undirected adjacency, every node present
    (for*/fold ([a (for/hash ([k (in-hash-keys m)]) (values k '()))])
               ([(k ns) m] [n (if (list? ns) ns (list ns))])
      (hash-update (hash-update a k (λ (l) (cons n l)) '()) n (λ (l) (cons k l)) '())))
  (for/fold ([label (hash)] [next 0] #:result label)
            ([s (sort (hash-keys adj) value<?)] #:unless (hash-has-key? label s))
    (let loop ([label (hash-set label s next)] [todo (list s)])
      (if (null? todo)
          (values label (+ next 1))
          (let-values ([(label new)
                        (for/fold ([label label] [new '()]) ([n (hash-ref adj (car todo))]
                                                             #:unless (hash-has-key? label n))
                          (values (hash-set label n next) (cons n new)))])
            (loop label (append new (cdr todo))))))))
(define g:comps
  (case-lambda [(m) (g:comps-of m)]
               [(x m) ((mono-only 'comps) x m)]))

(define g:bfs
  (case-lambda [(g) ((dyad-only 'bfs) g)]
               [(g s) (distances g (if (list? s) s (list s)))]))
