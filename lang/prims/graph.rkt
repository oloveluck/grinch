#lang racket/base
;; Graph primitives. A graph is an immutable hash: node → sorted list of its neighbours.
;; It is a single value (not a list), so `each` and pervasion treat it as an atom.
(require racket/list "core.rkt")
(provide g:graph g:nodes g:next g:bfs)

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

;; nodes: the graph's nodes, sorted. Every per-node result (bfs) is aligned with this list.
(define (nodes-of g) (sort (hash-keys g) value<?))
(define (g:nodes g) (nodes-of g))

;; next: `g next n` = the neighbours of n (sorted); applies to each item of a list of nodes.
;; Monadic: the neighbour list of every node, aligned with `nodes`.
(define g:next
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
(define g:bfs
  (case-lambda [(g) ((dyad-only 'bfs) g)]
               [(g s) (distances g (if (list? s) s (list s)))]))
