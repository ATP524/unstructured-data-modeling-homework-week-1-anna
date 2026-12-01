-- Homework 1, Part D: score the frozen rankings against the confirmed ground truth (original Part D spec).
-- Only CONFIRMED intervals count (REJECTED are kept in hw1_ground_truth for the record). Definitions:
--   qualifies   same lesson_slug AND the chunk and an accepted interval overlap for a positive duration:
--               chunk_start < interval_end AND chunk_end > interval_start (touching a boundary alone does not count)
--   Hit@3       per method: questions with a qualifying result in the top 3, divided by 8 (all scored questions).
--               A completed search with no results is a miss; FAILED or missing runs are counted separately, not as
--               completed searches.
--   jump error  for the highest-ranked qualifying result: 0 if jump_second is inside an interval it overlaps,
--               otherwise the distance to the nearest endpoint; with several overlapped intervals, the smallest.
--   paired      only questions both methods hit; median jump error per method and the shared question count;
--               N/A for both medians if there are no shared hits.
-- Caveat recorded with the scores: intervals come from cue timestamps and CHARACTER times are estimated from character
-- position, so jump error partly measures CHARACTER's time-estimation drift. Chunk length and text also differ
-- between methods, so not every ranking difference is a timestamp effect.

-- @runbook:begin D1.build role=BUILD cost=none reads=hw1_ranked_results,hw1_run_log,hw1_ground_truth,hw1_questions writes=hw1_d_qualifying,hw1_d_best_hit,hw1_d_scores,hw1_d_question_detail purpose=[D.score] Qualifying results, best hit per question and method, Hit@3 and paired median timestamp error
CREATE OR REPLACE TABLE hw1_d_qualifying AS
SELECT r.question_id, r.method, r.rank, r.source_id, r.lesson_slug, r.start_second, r.end_second, r.jump_second,
       g.interval_id, ROUND(g.interval_start, 1) AS interval_start, ROUND(g.interval_end, 1) AS interval_end,
       ROUND(LEAST(r.end_second, g.interval_end) - GREATEST(r.start_second, g.interval_start), 1) AS overlap_seconds,
       ROUND(GREATEST(g.interval_start - r.jump_second, r.jump_second - g.interval_end, 0), 1)    AS jump_error_seconds
FROM hw1_ranked_results r
JOIN hw1_ground_truth g
  ON g.question_id = r.question_id
 AND g.lesson_slug = r.lesson_slug
 AND g.status = 'CONFIRMED'
 AND r.start_second < g.interval_end
 AND r.end_second > g.interval_start;

CREATE OR REPLACE TABLE hw1_d_best_hit AS
SELECT question_id, method, rank AS best_rank, source_id, jump_second,
       MIN(jump_error_seconds) AS jump_error_seconds,                 -- smallest over the intervals it overlaps
       ARRAY_AGG(interval_id) WITHIN GROUP (ORDER BY interval_id) AS intervals_overlapped,
       MAX(overlap_seconds) AS max_overlap_seconds
FROM hw1_d_qualifying
GROUP BY question_id, method, rank, source_id, jump_second
QUALIFY ROW_NUMBER() OVER (PARTITION BY question_id, method ORDER BY rank) = 1;

CREATE OR REPLACE TABLE hw1_d_scores AS
WITH methods AS (SELECT column1 AS method FROM VALUES ('CHARACTER'), ('CUE')),
runs AS (
    SELECT m.method,
           COUNT_IF(l.status = 'OK')        AS searches_ok,
           COUNT_IF(l.status = 'ZERO_ROWS') AS searches_zero_rows,
           COUNT_IF(l.status = 'FAILED')    AS searches_failed,
           8 - COUNT(l.question_id)          AS searches_missing
    FROM methods m
    LEFT JOIN hw1_run_log l ON l.method = m.method
    GROUP BY m.method
),
hits AS (
    SELECT m.method, COUNT(b.question_id) AS questions_hit
    FROM methods m
    LEFT JOIN hw1_d_best_hit b ON b.method = m.method
    GROUP BY m.method
),
paired AS (
    SELECT a.question_id, a.jump_error_seconds AS character_error, b.jump_error_seconds AS cue_error
    FROM hw1_d_best_hit a
    JOIN hw1_d_best_hit b ON b.question_id = a.question_id AND b.method = 'CUE'
    WHERE a.method = 'CHARACTER'
),
p AS (SELECT COUNT(*) AS paired_n, MEDIAN(character_error) AS character_median, MEDIAN(cue_error) AS cue_median FROM paired)
SELECT h.method,
       h.questions_hit,
       8                                         AS scored_questions,
       ROUND(h.questions_hit / 8.0, 3)           AS hit_at_3,
       r.searches_ok, r.searches_zero_rows, r.searches_failed, r.searches_missing,
       p.paired_n,
       IFF(p.paired_n = 0, 'N/A',
           TO_VARCHAR(ROUND(IFF(h.method = 'CHARACTER', p.character_median, p.cue_median), 1))) AS paired_median_jump_error_seconds
FROM hits h
JOIN runs r ON r.method = h.method
CROSS JOIN p
ORDER BY h.method;

-- Per question and method, for the diagnosis: best qualifying rank, jump, the interval it overlapped, error and signed
-- drift (negative = jumps before the evidence starts), chunk length, and what ranked first.
CREATE OR REPLACE TABLE hw1_d_question_detail AS
SELECT q.question_id, q.question_text, m.method,
       IFF(b.question_id IS NULL, 'MISS', 'HIT')              AS hit_at_3,
       b.best_rank, b.source_id AS best_source_id, b.jump_second, b.jump_error_seconds,
       ROUND(b.jump_second - g.interval_start, 1)            AS jump_minus_interval_start,
       g.interval_id, ROUND(g.interval_start, 1) AS interval_start, ROUND(g.interval_end, 1) AS interval_end,
       ROUND(c.end_second - c.start_second, 1)               AS best_chunk_seconds,
       r1.source_id AS rank1_source_id, ROUND(r1.score, 4) AS rank1_score,
       l.status AS run_status
FROM hw1_questions q
CROSS JOIN (SELECT column1 AS method FROM VALUES ('CHARACTER'), ('CUE')) m
LEFT JOIN hw1_d_best_hit b ON b.question_id = q.question_id AND b.method = m.method
LEFT JOIN hw1_d_qualifying g ON g.question_id = b.question_id AND g.method = b.method AND g.rank = b.best_rank
                            AND g.jump_error_seconds = b.jump_error_seconds
LEFT JOIN hw1_chunks c ON c.source_id = b.source_id
LEFT JOIN hw1_ranked_results r1 ON r1.question_id = q.question_id AND r1.method = m.method AND r1.rank = 1
LEFT JOIN hw1_run_log l ON l.question_id = q.question_id AND l.method = m.method
WHERE q.is_scored
QUALIFY ROW_NUMBER() OVER (PARTITION BY q.question_id, m.method ORDER BY g.interval_id) = 1;
-- @runbook:end D1.build

-- Expect 0 rows each: 1. a question/method with more than one best hit; 2. a qualifying row that does not really
-- overlap for a positive duration or is in the wrong lesson.
-- @runbook:begin D1.check role=CHECK expect=zero_rows,zero_rows purpose=[D.score] One best hit per question and method; every qualifying row overlaps for a positive duration in the same lesson (expect 0 rows each)
SELECT question_id, method, COUNT(*) AS best_hits FROM hw1_d_best_hit GROUP BY ALL HAVING COUNT(*) > 1;

SELECT q.question_id, q.method, q.source_id, q.interval_id, q.overlap_seconds
FROM hw1_d_qualifying q
JOIN hw1_ground_truth g ON g.question_id = q.question_id AND g.interval_id = q.interval_id
WHERE q.overlap_seconds <= 0 OR q.lesson_slug <> g.lesson_slug;
-- @runbook:end D1.check

-- @runbook:begin D1.output role=OUTPUT purpose=[D.score] Hit@3 and paired median jump error per method; then per-question detail (exported as d_scores.csv, d_question_detail.csv)
SELECT * FROM hw1_d_scores ORDER BY method;

SELECT * FROM hw1_d_question_detail ORDER BY question_id, method;
-- @runbook:end D1.output

-- Top 3 for both methods side by side, per question, for the review (D.review cell).
-- @runbook:begin D1.output_review role=OUTPUT purpose=[D.review] Top 3 per question for both methods: jump, length, qualifies, text preview
SELECT r.question_id, r.method, r.rank, r.source_id, fmt_ts(r.jump_second) AS jump,
       ROUND(r.end_second - r.start_second, 1) AS chunk_seconds, ROUND(r.score, 4) AS score,
       IFF(q.rank IS NOT NULL, 'qualifies', '') AS qualifies,
       LEFT(c.chunk_text, 160) AS preview
FROM hw1_ranked_results r
JOIN hw1_chunks c ON c.source_id = r.source_id
LEFT JOIN (SELECT DISTINCT question_id, method, rank FROM hw1_d_qualifying) q
       ON q.question_id = r.question_id AND q.method = r.method AND q.rank = r.rank
ORDER BY r.question_id, r.method, r.rank;
-- @runbook:end D1.output_review

-- Where the chunk that holds the answer ranked, beyond the saved top 3 (used for the Q8 diagnosis in
-- hw1_analyst_notes.md). Read-only: recomputes cosine scores from the saved embeddings and changes no frozen ranking.
-- Change the question literal to inspect another miss.
-- @runbook:begin D1.explore_truth_rank role=EXPLORE cost=none purpose=[D.diagnosis] For one question: each method's top 3 plus every chunk that overlaps a confirmed interval, with its full rank and score
WITH q AS (SELECT embedding FROM hw1_question_embeddings WHERE question_id = 'Q8'),
gt AS (SELECT lesson_slug, interval_start, interval_end FROM hw1_ground_truth WHERE question_id = 'Q8' AND status = 'CONFIRMED'),
ranked AS (
    SELECT e.method, e.source_id, c.lesson_slug, ROUND(c.start_second, 1) AS start_second, ROUND(c.end_second, 1) AS end_second,
           ROUND(VECTOR_COSINE_SIMILARITY(e.embedding, q.embedding), 4) AS score,
           ROW_NUMBER() OVER (PARTITION BY e.method ORDER BY VECTOR_COSINE_SIMILARITY(e.embedding, q.embedding) DESC, e.source_id) AS full_rank,
           LEFT(c.chunk_text, 200) AS preview
    FROM hw1_chunk_embeddings e
    CROSS JOIN q
    JOIN hw1_chunks c ON c.source_id = e.source_id
)
SELECT r.method, r.full_rank, r.source_id, r.start_second, r.end_second, r.score,
       IFF(g.lesson_slug IS NOT NULL, 'overlaps confirmed interval', '') AS truth, r.preview
FROM ranked r
LEFT JOIN gt g ON g.lesson_slug = r.lesson_slug AND r.start_second < g.interval_end AND r.end_second > g.interval_start
WHERE r.full_rank <= 3 OR g.lesson_slug IS NOT NULL
ORDER BY r.method, r.full_rank;
-- @runbook:end D1.explore_truth_rank
