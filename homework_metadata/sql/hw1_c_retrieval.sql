-- Homework 1, Part C: controlled retrieval comparison of the CHARACTER and CUE corpora.
-- Controls held equal for both methods (C.controls cell shows them):
--   same input view (hw1_chunks: same two lessons, same text rule TRIM(REGEXP_REPLACE(text, '\\s+', ' '))),
--   same embedding model ($text_embed_model, the lab's), same embedding rule as the lab's 06b/09c (documents as-is,
--   queries prefixed 'query: '), same questions (Q1-Q8, question text only), same ranking (cosine similarity),
--   same top-k ($hw1_top_k = 3), same deterministic tie-break (source_id ascending), same jump rule (chunk start).
-- The evidence intervals (D.0) are never read here: the scored run cannot be tuned on them.

-- C1. Embeddings: one AI_EMBED call per chunk and per question (U1 included, for Part E's same workflow).
-- @runbook:begin C1.build role=BUILD cost=ai reads=hw1_chunks,hw1_questions writes=hw1_chunk_embeddings,hw1_question_embeddings config=text_embed_model purpose=[C.embed] AI_EMBED every chunk of both corpora and every question (query prefix as in the lab)
CREATE OR REPLACE TABLE hw1_chunk_embeddings AS
SELECT source_id, method, $text_embed_model AS embedding_model,
       AI_EMBED($text_embed_model, chunk_text) AS embedding
FROM hw1_chunks;

CREATE OR REPLACE TABLE hw1_question_embeddings AS
SELECT question_id, question_text, is_scored, $text_embed_model AS embedding_model,
       AI_EMBED($text_embed_model, 'query: ' || question_text) AS embedding
FROM hw1_questions;
-- @runbook:end C1.build

-- Every chunk and question has an embedding from the same model. Expect 0 rows each.
-- @runbook:begin C1.check role=CHECK expect=zero_rows,zero_rows purpose=[C.embed] Every chunk and question embedded with the same model (expect 0 rows each)
SELECT c.method, c.source_id
FROM hw1_chunks c
LEFT JOIN hw1_chunk_embeddings e ON e.source_id = c.source_id
WHERE e.embedding IS NULL OR e.embedding_model <> $text_embed_model;

SELECT q.question_id
FROM hw1_questions q
LEFT JOIN hw1_question_embeddings e ON e.question_id = q.question_id
WHERE e.embedding IS NULL OR e.embedding_model <> $text_embed_model;
-- @runbook:end C1.check

-- C2. Rank each corpus separately, top 3 per scored question and method, and log every one of the 16 pairs.
-- Freeze guard: once ranked_results.csv is exported (C.export cell writes hw1_ranking_freeze), this step stops with
-- an error instead of replacing the submitted rankings ("Do not rerun searches to change those rankings after export").
-- @runbook:begin C2.build role=BUILD cost=none reads=hw1_chunks,hw1_questions,hw1_chunk_embeddings,hw1_question_embeddings writes=hw1_ranked_results,hw1_run_log config=hw1_top_k purpose=[C.rank] Top 3 per scored question and method (cosine, tie-break source_id, jump = chunk start) and a run log of all 16 pairs
CREATE TABLE IF NOT EXISTS hw1_ranking_freeze (
    frozen_at TIMESTAMP_TZ, run_id VARCHAR, ranked_rows NUMBER, run_log_rows NUMBER,
    ranked_md5 VARCHAR, run_log_md5 VARCHAR, note VARCHAR);

SELECT IFF(COUNT(*) = 0, 0,
           TO_NUMBER('FROZEN: rankings were exported (hw1_ranking_freeze); the README forbids rerunning searches after export')) AS freeze_guard
FROM hw1_ranking_freeze;

CREATE OR REPLACE TABLE hw1_ranked_results AS
WITH pairs AS (
    SELECT q.question_id, m.method
    FROM hw1_questions q
    CROSS JOIN (SELECT column1 AS method FROM VALUES ('CHARACTER'), ('CUE')) m
    WHERE q.is_scored                                  -- U1 is not part of the ranking export
),
scored AS (
    SELECT p.question_id, p.method, c.source_id, c.lesson_slug, c.start_second, c.end_second,
           VECTOR_COSINE_SIMILARITY(e.embedding, qe.embedding) AS score
    FROM pairs p
    JOIN hw1_question_embeddings qe ON qe.question_id = p.question_id
    JOIN hw1_chunk_embeddings e     ON e.method = p.method
    JOIN hw1_chunks c               ON c.source_id = e.source_id
)
SELECT question_id, method,
       ROW_NUMBER() OVER (PARTITION BY question_id, method ORDER BY score DESC, source_id) AS rank,
       source_id, lesson_slug,
       ROUND(start_second, 1) AS start_second,
       ROUND(end_second, 1)   AS end_second,
       ROUND(start_second, 1) AS jump_second,        -- jump rule (both methods): the chunk's start
       score,
       $runbook_run_id        AS run_id
FROM scored
QUALIFY rank <= $hw1_top_k;

-- One row per scored question x method (16), including pairs that returned zero rows. A failed statement is logged
-- as FAILED by the notebook cell, which catches the error.
CREATE OR REPLACE TABLE hw1_run_log AS
SELECT p.question_id, p.method,
       $runbook_run_id                                   AS run_id,
       CURRENT_TIMESTAMP()                               AS ran_at,
       COUNT(r.rank)                                     AS rows_returned,
       IFF(COUNT(r.rank) = 0, 'ZERO_ROWS', 'OK')         AS status,
       NULL::VARCHAR                                     AS error,
       MAX(r.score)                                      AS top_score,
       MAX_BY(r.source_id, -r.rank)                      AS top_source_id,
       $text_embed_model                                 AS embedding_model,
       $hw1_top_k                                        AS top_k,
       LAST_QUERY_ID()                                   AS ranking_query_id
FROM (SELECT q.question_id, m.method
      FROM hw1_questions q
      CROSS JOIN (SELECT column1 AS method FROM VALUES ('CHARACTER'), ('CUE')) m
      WHERE q.is_scored) p
LEFT JOIN hw1_ranked_results r ON r.question_id = p.question_id AND r.method = p.method
GROUP BY p.question_id, p.method;
-- @runbook:end C2.build

-- Expect 0 rows each: 1. run log is not exactly 16 rows (8 questions x 2 methods); 2. more than 48 ranked rows or a
-- rank outside 1..3; 3. U1 in either table.
-- @runbook:begin C2.check role=CHECK expect=zero_rows,zero_rows,zero_rows purpose=[C.rank] 16 run-log rows, at most 48 ranked rows with ranks 1-3, no U1 (expect 0 rows each)
SELECT COUNT(*) AS run_log_rows FROM hw1_run_log HAVING COUNT(*) <> 16;

SELECT COUNT(*) AS ranked_rows, MIN(rank) AS min_rank, MAX(rank) AS max_rank
FROM hw1_ranked_results
HAVING COUNT(*) > 48 OR MIN(rank) < 1 OR MAX(rank) > 3;

SELECT 'ranked' AS tbl, question_id FROM hw1_ranked_results WHERE question_id = 'U1'
UNION ALL
SELECT 'run_log', question_id FROM hw1_run_log WHERE question_id = 'U1';
-- @runbook:end C2.check

-- The export, exactly the README columns: question_id,method,rank,source_id,lesson_slug,start_second,end_second,jump_second
-- @runbook:begin C2.output_ranked role=OUTPUT purpose=[C.export] ranked_results.csv (README columns, one-based ranks, seconds)
SELECT question_id, method, rank, source_id, lesson_slug, start_second, end_second, jump_second
FROM hw1_ranked_results
ORDER BY question_id, method, rank;
-- @runbook:end C2.output_ranked

-- @runbook:begin C2.output_log role=OUTPUT purpose=[C.export] run_log.csv (all 16 scored question/method pairs)
SELECT question_id, method, run_id, ran_at, status, rows_returned, error, ROUND(top_score, 4) AS top_score,
       top_source_id, embedding_model, top_k, ranking_query_id
FROM hw1_run_log
ORDER BY question_id, method;
-- @runbook:end C2.output_log
