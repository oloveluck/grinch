#lang racket/base
;; Maps and graphs. A map is an immutable hash from keys to values; a graph is the map
;; node → sorted list of its neighbours. Either is a single value (not a list), so `each` and
;; pervasion treat it as an atom.
(require racket/list "core.rkt")
(provide g:graph g:nodes g:at g:dict g:bfs g:comps)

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
(define g:at
  (case-lambda [(g) (map (λ (n) (hash-ref g n '())) (nodes-of g))]
               [(g ns) ((pervade1 (λ (n) (hash-ref g n '()))) ns)]))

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
