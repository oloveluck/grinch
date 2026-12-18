#!/usr/bin/env bb
;; Summarise one solver transcript (stream-json from solve.bb).
;;
;;   experiment/report.bb experiment/logs/dayNN-….jsonl
;;
;; Prints: turns, cost, how many times the program was run, how many runs
;; failed (lex/parse/runtime errors), any tool calls that were refused (attempts
;; to leave the arena), files read, and the solver's final report.
(ns report
  (:require [cheshire.core :as json]
            [clojure.string :as str]))

;; ---- pure core -----------------------------------------------------------------

(defn events [text]
  (->> (str/split-lines text)
       (remove str/blank?)
       (keep #(try (json/parse-string % true) (catch Exception _ nil)))))

(defn content-blocks [type evs]
  (for [e evs :when (= type (:type e))
        b (get-in e [:message :content])
        :when (map? b)]
    b))

(defn tool-uses [evs] (filter #(= "tool_use" (:type %)) (content-blocks "assistant" evs)))
(defn tool-results [evs] (filter #(= "tool_result" (:type %)) (content-blocks "user" evs)))

(defn result-text [r]
  (let [c (:content r)]
    (if (string? c) c (str/join "\n" (keep :text c)))))

(defn summary [evs]
  (let [uses    (tool-uses evs)
        by-id   (into {} (map (juxt :tool_use_id identity) (tool-results evs)))
        refused-ids (set (map :tool_use_id (:permission_denials (last (filter #(= "result" (:type %)) evs)))))
        runs    (filter #(and (= "Bash" (:name %))
                              (not (refused-ids (:id %)))
                              (re-find #"(^|[;&|(]\s*|\btime\s+)\./grinch\b" (str (get-in % [:input :command]))))
                        uses)
        failed  (filter #(let [r (by-id (:id %))]
                           (or (:is_error r) (re-find #"grinch:|error" (result-text r))))
                        runs)
        final   (last (filter #(= "result" (:type %)) evs))]
    {:turns        (:num_turns final)
     :cost-usd     (:total_cost_usd final)
     :minutes      (some-> (:duration_ms final) (/ 60000.0))
     :program-runs (count runs)
     :failed-runs  (count failed)
     :errors       (vec (for [u failed] (first (str/split-lines (result-text (by-id (:id u)))))))
     :refused      (vec (:permission_denials final))
     :outside-arena (vec (for [u uses
                               :let [in (pr-str (:input u))]
                               :when (re-find #"\.\./|/grinch/|/sandbox/(?!grinch-arena)" in)]
                           [(:name u) in]))
     :reads        (vec (distinct (keep #(get-in % [:input :file_path]) (filter #(= "Read" (:name %)) uses))))
     :report       (:result final)}))

;; ---- effects -------------------------------------------------------------------

(defn -main [& [path]]
  (let [s (summary (events (slurp path)))]
    (doseq [k [:turns :cost-usd :minutes :program-runs :failed-runs :errors :refused :outside-arena :reads]]
      (println (str (name k) ":") (pr-str (get s k))))
    (println "\n--- solver report ---\n" (:report s))))

(when (= *file* (System/getProperty "babashka.file"))
  (apply -main *command-line-args*))
