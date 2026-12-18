#!/usr/bin/env bb
;; Run one isolated solver attempt on a day.
;;
;;   experiment/solve.bb DAY [MODEL]
;;
;; The solver is a fresh headless Claude Code session in an arena folder OUTSIDE
;; this repo. It sees only: SPEC.md (the language rules), the puzzle, example
;; and real input, its own solution.grinch, and a `./grinch FILE` command that
;; runs the solution. File tools are confined to the arena (--restricted), Bash
;; is limited to ./grinch, and the full transcript is kept in experiment/logs/.
(ns solve
  (:require [babashka.fs :as fs]
            [babashka.process :as p]
            [clojure.string :as str]))

;; ---- pure core -----------------------------------------------------------------

(defn day-tag [n] (format "day%02d" n))

(def solver-prompt
  "You are solving an Advent of Code puzzle in grinch, a programming language you have
never seen. SPEC.md in this folder is its complete definition; it is all you know
about the language, so read it carefully.

- puzzle.md is the puzzle. examples/ holds example inputs from it; input.txt, if present, is the real input.
- Write your program in solution.grinch, using only the emoji from SPEC.md.
  If solution.grinch already has a part 1, keep it working and add part 2.
- Run it with: ./grinch examples/<file>   or   ./grinch input.txt
  That is the only command available to you.
- Get the examples right before running the real input.

When done, reply with exactly these sections:
ANSWERS: your results on the examples, and on the real input if there is one
PROGRAM: the final solution.grinch
DIFFICULTIES: what in the spec was unclear, wrong or missing, and which errors you hit
WISHES: constructs you wished the language had for this puzzle, and why")

(defn wrapper-script [cli]
  (str "#!/usr/bin/env bash\n"
       "set -euo pipefail\n"
       "[ $# -eq 1 ] || { echo 'usage: ./grinch INPUT_FILE' >&2; exit 2; }\n"
       "exec racket " cli " run-file solution.grinch \"$1\"\n"))

(defn claude-args [model]
  (cond-> ["claude" "-p" solver-prompt
           "--restricted"
           "--strict-mcp-config"
           "--tools" "Read,Write,Edit,Glob,Grep,Bash"
           "--allowedTools" "Read" "Write" "Edit" "Glob" "Grep" "Bash(./grinch:*)"
           "--permission-mode" "dontAsk"
           "--output-format" "stream-json" "--verbose"
           "--no-session-persistence"]
    model (into ["--model" model])))

;; ---- effects -------------------------------------------------------------------

(defn copy-if-exists [src dst] (when (fs/exists? src) (fs/copy src dst {:replace-existing true})))

(defn setup-arena! [repo arena tag]
  (fs/delete-tree arena)
  (fs/create-dirs (fs/path arena "examples"))
  (p/shell {:dir (str repo)} "racket" "lang/cli.rkt" "spec")
  (fs/copy (fs/path repo "SPEC.md") (fs/path arena "SPEC.md"))
  (fs/copy (fs/path repo "puzzles" (str tag ".md")) (fs/path arena "puzzle.md"))
  (copy-if-exists (fs/path repo "inputs" (str tag ".txt")) (fs/path arena "input.txt"))
  (doseq [f (fs/glob (fs/path repo "examples") (str tag "*.txt"))]
    (fs/copy f (fs/path arena "examples" (str (fs/file-name f)))))
  (copy-if-exists (fs/path repo "solutions" (str tag ".grinch")) (fs/path arena "solution.grinch"))
  (spit (str (fs/path arena "grinch")) (wrapper-script (str (fs/path repo "lang" "cli.rkt"))))
  (fs/set-posix-file-permissions (fs/path arena "grinch") "rwxr-xr-x"))

(defn -main [& [day model]]
  (let [n     (or (some-> day parse-long) (throw (ex-info "usage: solve.bb DAY [MODEL]" {})))
        tag   (day-tag n)
        repo  (fs/canonicalize (fs/parent (fs/parent *file*)))
        arena (fs/path (fs/parent repo) "grinch-arena" tag)
        stamp (str/replace (str (java.time.LocalDateTime/now)) #"[:.]" "-")
        log   (fs/path repo "experiment" "logs" (str tag "-" stamp ".jsonl"))]
    (setup-arena! repo arena tag)
    (fs/create-dirs (fs/parent log))
    (println "solver running in" (str arena) "→ transcript" (str log))
    @(apply p/process {:dir (str arena) :out (fs/file log) :err :inherit :in ""} (claude-args model))
    (let [sol (fs/path arena "solution.grinch")
          kept (fs/path repo "experiment" "attempts" (str tag "-" stamp ".grinch"))]
      (when (fs/exists? sol)
        (fs/create-dirs (fs/parent kept))
        (fs/copy sol kept)
        (println "solution kept at" (str kept))))
    (println "final report: experiment/report.bb" (str log))))

(when (= *file* (System/getProperty "babashka.file"))
  (apply -main *command-line-args*))
