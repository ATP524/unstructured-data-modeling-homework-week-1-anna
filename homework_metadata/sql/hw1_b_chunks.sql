-- Homework 1, Part B: two chunk corpora over the two assigned lessons only.
--   CHARACTER: the lab's 04b split (1,500 characters, 200 overlap), times estimated from character position.
--   CUE:       the raw transcript:cues array grouped into ~40 s windows by cue start time (README SQL hint).
-- Every chunk gets source_id, method, lesson_slug, chunk_text, start_second, end_second (requirement 1).
-- Source IDs are <slug>:char:NNNN and <slug>:cue:NNNN (LPAD 4). A CUE bucket number can skip across a pause longer
-- than one bucket (0002 -> 0004); that is expected and harmless, because ranking ties break on source_id.
-- Text rule for both corpora (also used by retrieval in Part C): TRIM(REGEXP_REPLACE(text, '\\s+', ' ')).

-- ---------------------------------------------------------------------------------------------------------------
-- B1. Cue table: every cue of every assigned transcript, never silently dropped.
-- Assumption handling (README): if a lesson ever has more than one transcript row, the latest fetched_at is used
-- (B1.check_one_row reports it). Cues keep their array order (cue_index = FLATTEN index).
-- Exclusions are labelled by rule, so the README filter and the hygiene filter are reported separately:
--   README_FILTER       the README hint's WHERE: cue_start >= 0 AND cue_end > cue_start (null times fail it too)
--   HYGIENE_EMPTY_TEXT  valid times but no spoken text (nothing to embed or quote)
-- @runbook:begin B1.build role=BUILD cost=none reads=hw1_assigned_lessons,atp524.lesson_transcripts writes=hw1_cues purpose=[B.cues] Flatten transcript:cues in array order; label every excluded cue with its rule and reason
CREATE OR REPLACE TABLE hw1_cues AS
WITH latest AS (
    SELECT t.lesson_slug, t.run_id, t.transcript
    FROM atp524.lesson_transcripts t
    JOIN hw1_assigned_lessons a ON a.lesson_slug = t.lesson_slug
    QUALIFY ROW_NUMBER() OVER (PARTITION BY t.lesson_slug ORDER BY t.fetched_at DESC, t.run_id) = 1
),
cues AS (
    SELECT l.lesson_slug, l.run_id,
           c.index                                  AS cue_index,
           TRY_TO_DOUBLE(c.value:start::VARCHAR)    AS cue_start,
           TRY_TO_DOUBLE(c.value:end::VARCHAR)      AS cue_end,
           c.value:text::VARCHAR                    AS cue_text
    FROM latest l,
         LATERAL FLATTEN(INPUT => l.transcript:cues) c
)
SELECT lesson_slug, run_id, cue_index, cue_start, cue_end, cue_text,
       CASE WHEN cue_start IS NULL OR cue_end IS NULL OR cue_start < 0 OR cue_end <= cue_start THEN 'README_FILTER'
            WHEN cue_text IS NULL OR TRIM(cue_text) = ''                                        THEN 'HYGIENE_EMPTY_TEXT'
       END AS exclude_rule,
       CASE WHEN cue_start IS NULL OR cue_end IS NULL THEN 'start or end is not a number'
            WHEN cue_start < 0                        THEN 'negative start'
            WHEN cue_end <= cue_start                 THEN 'end is not after start'
            WHEN cue_text IS NULL OR TRIM(cue_text) = '' THEN 'empty cue text'
       END AS exclude_reason,
       exclude_rule IS NULL AS included
FROM cues;
-- @runbook:end B1.build

-- Assumption 1 (README): one transcript row per lesson. Expect 0 rows.
-- @runbook:begin B1.check_one_row role=CHECK expect=zero_rows purpose=[B.assumption 1] One transcript row per assigned lesson (expect 0 rows)
SELECT a.lesson_slug, COUNT(t.lesson_slug) AS transcript_rows
FROM hw1_assigned_lessons a
LEFT JOIN atp524.lesson_transcripts t ON t.lesson_slug = a.lesson_slug
GROUP BY a.lesson_slug
HAVING COUNT(t.lesson_slug) <> 1;
-- @runbook:end B1.check_one_row

-- Assumption 2 (README): cues are in chronological array order, i.e. no cue starts before the cue above it.
-- Compared over all cues with a numeric start, in FLATTEN index order. Expect 0 rows.
-- @runbook:begin B1.check_order role=CHECK expect=zero_rows purpose=[B.assumption 2] Cues in chronological array order (expect 0 rows)
SELECT lesson_slug, cue_index, cue_start, prev_cue_start
FROM (SELECT lesson_slug, cue_index, cue_start,
             LAG(cue_start) OVER (PARTITION BY lesson_slug ORDER BY cue_index) AS prev_cue_start
      FROM hw1_cues
      WHERE cue_start IS NOT NULL)
WHERE cue_start < prev_cue_start;
-- @runbook:end B1.check_order

-- Every cue the filters excluded, with its rule (README count requirement). 0 rows means nothing was excluded.
-- @runbook:begin B1.output role=OUTPUT purpose=[B.cues] Cue counts per lesson (raw, README-filter excluded, hygiene excluded, included), then every excluded cue
SELECT lesson_slug,
       COUNT(*)                                        AS raw_cues,
       COUNT_IF(exclude_rule = 'README_FILTER')        AS readme_filter_excluded,
       COUNT_IF(exclude_rule = 'HYGIENE_EMPTY_TEXT')   AS hygiene_excluded,
       COUNT_IF(included)                              AS included_cues
FROM hw1_cues
GROUP BY lesson_slug
ORDER BY lesson_slug;

SELECT lesson_slug, cue_index, cue_start, cue_end, exclude_rule, exclude_reason, LEFT(cue_text, 120) AS cue_text
FROM hw1_cues
WHERE NOT included
ORDER BY lesson_slug, cue_index;
-- @runbook:end B1.output

-- ---------------------------------------------------------------------------------------------------------------
-- B2. CHARACTER corpus: the lab's 04b, limited to the two assigned lessons (same cleaning, splitter, time estimate).
-- A chunk the splitter changed so it cannot be found in the text gets no position; it is kept with
-- included = FALSE and a reason, and reported in B4, instead of getting a made-up time.
-- @runbook:begin B2.build role=BUILD cost=none reads=hw1_assigned_lessons,atp524.lesson_transcripts writes=hw1_chunks_character config=hw1_chunk_chars,hw1_chunk_overlap purpose=[B.CHARACTER] 1,500-character chunks with 200 overlap, start/end estimated from character position and duration
CREATE OR REPLACE TABLE hw1_chunks_character AS
WITH clean AS (
    SELECT t.lesson_slug, t.duration_seconds,
           TRIM(REGEXP_REPLACE(t.transcript_text, '[ \\t]+', ' ')) AS full_text
    FROM atp524.lesson_transcripts t
    JOIN hw1_assigned_lessons a ON a.lesson_slug = t.lesson_slug
    WHERE TRIM(t.transcript_text) <> ''
    QUALIFY ROW_NUMBER() OVER (PARTITION BY t.lesson_slug ORDER BY t.fetched_at DESC, t.run_id) = 1
),
split AS (
    SELECT c.lesson_slug, c.duration_seconds,
           LENGTH(c.full_text)                       AS total_characters,
           s.index                                   AS chunk_index,
           s.value::VARCHAR                          AS piece,
           POSITION(s.value::VARCHAR IN c.full_text) AS start_char      -- 1-based; 0 = not found
    FROM clean c,
         LATERAL FLATTEN(INPUT => SNOWFLAKE.CORTEX.SPLIT_TEXT_RECURSIVE_CHARACTER(
             c.full_text, 'none', $hw1_chunk_chars, $hw1_chunk_overlap)) s
)
SELECT lesson_slug || ':char:' || LPAD(chunk_index::VARCHAR, 4, '0')     AS source_id,
       'CHARACTER'                                                        AS method,
       lesson_slug, chunk_index,
       NULLIF(start_char, 0)                                              AS start_char,
       NULLIF(start_char, 0) + LENGTH(piece) - 1                          AS end_char,
       ROUND((NULLIF(start_char, 0) - 1) / total_characters * duration_seconds, 1) AS start_second,
       ROUND(LEAST(NULLIF(start_char, 0) - 1 + LENGTH(piece), total_characters)
             / total_characters * duration_seconds, 1)                    AS end_second,
       NULL::NUMBER                                                       AS cue_count,
       TRIM(REGEXP_REPLACE(piece, '\\s+', ' '))                           AS chunk_text,
       start_char > 0                                                     AS included,
       IFF(start_char > 0, NULL, 'chunk text not found in the cleaned transcript, so it has no position or time') AS exclude_reason
FROM split;
-- @runbook:end B2.build

-- ---------------------------------------------------------------------------------------------------------------
-- B3. CUE corpus. Grouping rule (README hint): an included cue belongs to bucket FLOOR(cue_start / $hw1_bucket_seconds).
-- A window is all cues of one bucket: it starts at its first cue's start and ends at its last cue's end, so a cue is
-- never cut at a window boundary (a cue from 39 to 42 s stays whole in bucket 0, and that window ends at 42 s).
-- Windows are "roughly 40 s": a pause leaves a shorter window, the last window of a lesson is usually shorter, and a
-- long final cue can run past the bucket edge. B4 reports the actual lengths.
-- @runbook:begin B3.build role=BUILD cost=none reads=hw1_cues,hw1_chunks_character writes=hw1_chunks_cue,hw1_chunks config=hw1_bucket_seconds purpose=[B.CUE] Group included cues into 40 s start-time buckets; first cue start to last cue end; plus the hw1_chunks view of both corpora
CREATE OR REPLACE TABLE hw1_chunks_cue AS
SELECT lesson_slug || ':cue:' || LPAD(bucket_id::VARCHAR, 4, '0')                    AS source_id,
       'CUE'                                                                         AS method,
       lesson_slug,
       bucket_id                                                                     AS chunk_index,
       MIN(cue_index)                                                                AS first_cue_index,
       MAX(cue_index)                                                                AS last_cue_index,
       COUNT(*)                                                                      AS cue_count,
       MIN_BY(cue_start, cue_index)                                                  AS start_second,
       MAX_BY(cue_end, cue_index)                                                    AS end_second,
       TRIM(REGEXP_REPLACE(LISTAGG(cue_text, ' ') WITHIN GROUP (ORDER BY cue_index), '\\s+', ' ')) AS chunk_text
FROM (SELECT *, FLOOR(cue_start / $hw1_bucket_seconds)::INT AS bucket_id
      FROM hw1_cues
      WHERE included)
GROUP BY lesson_slug, bucket_id;

-- Both corpora in one shape, the only input Part C reads. Excluded CHARACTER rows (no position) are left out here
-- and listed in B4's exclusions output.
CREATE OR REPLACE VIEW hw1_chunks AS
SELECT source_id, method, lesson_slug, chunk_index, start_second, end_second, cue_count, chunk_text
FROM hw1_chunks_character
WHERE included
UNION ALL
SELECT source_id, method, lesson_slug, chunk_index, start_second, end_second, cue_count, chunk_text
FROM hw1_chunks_cue;
-- @runbook:end B3.build

-- Requirement 1: every chunk has a stable source ID, lesson slug, text, start and end. Expect 0 rows each.
-- @runbook:begin B3.check_req1 role=CHECK expect=zero_rows,zero_rows purpose=[B.req1] Every chunk has source_id, lesson_slug, text, start, end; source_id is unique (expect 0 rows each)
SELECT method, source_id, lesson_slug, start_second, end_second, LEFT(chunk_text, 80) AS preview
FROM hw1_chunks
WHERE source_id IS NULL OR lesson_slug IS NULL OR chunk_text IS NULL OR TRIM(chunk_text) = ''
   OR start_second IS NULL OR end_second IS NULL;

SELECT source_id, COUNT(*) AS copies
FROM hw1_chunks
GROUP BY source_id
HAVING COUNT(*) > 1;
-- @runbook:end B3.check_req1

-- Requirement 2: malformed time ranges, missing or skipped cues, unintended gaps. Expect 0 rows each.
--  1. malformed: start < 0 or end <= start, either method
--  2. missing/skipped cues: per lesson, raw = included + excluded, and every included cue is in exactly one window
--     (FLATTEN's index is always contiguous, so a lost cue shows up here, never as an index jump)
--  3. CUE windows overlapping in time (a window starting before the previous one ends)
--  4. CHARACTER text gaps: a chunk starting more than 2 characters after the previous one ends (lab 04c.check)
-- @runbook:begin B3.check_req2 role=CHECK expect=zero_rows,zero_rows,zero_rows,zero_rows purpose=[B.req2] Malformed ranges, cue reconciliation, overlapping windows, CHARACTER text gaps (expect 0 rows each)
SELECT method, source_id, start_second, end_second
FROM hw1_chunks
WHERE start_second < 0 OR end_second <= start_second;

SELECT c.lesson_slug, c.raw_cues, c.included_cues, c.excluded_cues, w.cues_in_windows
FROM (SELECT lesson_slug, COUNT(*) AS raw_cues, COUNT_IF(included) AS included_cues, COUNT_IF(NOT included) AS excluded_cues
      FROM hw1_cues GROUP BY lesson_slug) c
LEFT JOIN (SELECT lesson_slug, SUM(cue_count) AS cues_in_windows FROM hw1_chunks_cue GROUP BY lesson_slug) w
       ON w.lesson_slug = c.lesson_slug
WHERE c.raw_cues <> c.included_cues + c.excluded_cues
   OR COALESCE(w.cues_in_windows, 0) <> c.included_cues;

SELECT lesson_slug, source_id, start_second, prev_end_second
FROM (SELECT lesson_slug, source_id, start_second,
             LAG(end_second) OVER (PARTITION BY lesson_slug ORDER BY chunk_index) AS prev_end_second
      FROM hw1_chunks_cue)
WHERE start_second < prev_end_second;

SELECT lesson_slug, source_id, start_char, prev_end_char
FROM (SELECT lesson_slug, source_id, start_char,
             LAG(end_char) OVER (PARTITION BY lesson_slug ORDER BY chunk_index) AS prev_end_char
      FROM hw1_chunks_character
      WHERE included)
WHERE start_char > prev_end_char + 2; --a chunk that starts straight after with no overlap is prev_end_char + 1; +2 allows for space or newline the splitter dropped; thus, anything beyond is real missing text
-- @runbook:end B3.check_req2


-- ---------------------------------------------------------------------------------------------------------------
-- CHARACTER overlap review (supports B3.check_req2 statement 4, the CHARACTER text-gap check above).
-- EXPLORE sections: never run by a build and change no fingerprint. Run them from a worksheet in schema
-- ATP524_HW1, or from the notebook cell "[B.req2] CHARACTER overlap review (explore)".
--
-- Background: SPLIT_TEXT_RECURSIVE_CHARACTER returns only chunk text. B2.build reconstructs each chunk's place with
-- POSITION(piece IN full_text), so start_char / end_char are derived, not given. With 1,500-character chunks and
-- $hw1_chunk_overlap = 200, every chunk should start about 200 characters BEFORE the previous chunk ends.
--   overlap_chars = prev_end_char - start_char + 1   (end_char is inclusive, so +1 counts both endpoints)
--   > 0  chunks share text (expected)
--   = 0  they touch exactly (start_char = prev_end_char + 1)
--   < 0  a gap: text between the two chunks is in no chunk; B3.check_req2 fails once start_char > prev_end_char + 2
--
-- 1. Typical overlap range per lesson.
-- Intent:  one row per lesson summarising how far each included chunk starts relative to the previous one's end.
-- Purpose: show the gap check's margin. The check only fails at a negative overlap, so the range shows how far from
--          failing the data is, and whether the splitter behaved the same for both lessons.
-- Key analyst takeaways (2026-11-26 data, run 9be32ed6 transcripts):
--   * lab: 39 pairs, lecture: 34 pairs (each lesson's first chunk has no predecessor, so 40 and 35 chunks give 39, 34).
--   * start_char - prev_end_char ranged -198 to -190 (lab) and -198 to -183 (lecture). As overlap_chars
--     (= 1 - that difference) that is 191-199 (lab) and 184-199 (lecture): never near a gap. A difference of +1
--     means the chunks touch exactly; above +2, B3.check_req2 reports missing text.
--   * Overlap is a little under the configured 200 because the splitter cuts at a space or punctuation, not mid-word,
--     so chunks come out at 1,492-1,499 characters and the overlap shrinks by a few characters.
-- @runbook:begin B3.explore_overlap_range role=EXPLORE cost=none purpose=[B.req2] Typical CHARACTER overlap per lesson: start_char minus the previous chunk's end_char (min, max, pairs)
SELECT lesson_slug,
       MIN(start_char - prev_end_char) AS min_diff,      -- most negative = largest overlap
       MAX(start_char - prev_end_char) AS max_diff,      -- closest to a gap; B3.check_req2 fails only above +2
       COUNT(*)                        AS pairs          -- chunk pairs compared (chunks per lesson - 1)
FROM (SELECT lesson_slug, start_char,
             -- the previous chunk's last character in the same lesson, in split order (chunk_index)
             LAG(end_char) OVER (PARTITION BY lesson_slug ORDER BY chunk_index) AS prev_end_char
      FROM hw1_chunks_character
      WHERE included)                                     -- excluded chunks have no position (start_char is NULL)
WHERE prev_end_char IS NOT NULL                           -- drop each lesson's first chunk: nothing to compare with
GROUP BY lesson_slug
ORDER BY lesson_slug;
-- @runbook:end B3.explore_overlap_range

-- 2. Chunks with the smallest overlap.
-- Intent:  list the individual chunk pairs closest to a gap, with the character positions behind each overlap.
-- Purpose: when the range above narrows (or B3.check_req2 fails), this shows exactly which chunk and where, so the
--          source text can be read at those positions (SUBSTR(full_text, prev_end_char - 50, 100)).
-- Key analyst takeaways (2026-11-26 data):
--   * Smallest overlap is 184 characters (lecture char:0021, chunk 1,496 characters); the 10 smallest are 184-194.
--   * Both lessons appear in the list, so no lesson has a systematic splitting problem.
--   * chunk_chars below 1,500 on every row confirms the splitter trims to a word boundary, which is what reduces
--     the overlap below 200.
-- @runbook:begin B3.explore_smallest_overlap role=EXPLORE cost=none purpose=[B.req2] The 10 CHARACTER chunk pairs with the smallest overlap (positions, overlap and chunk length)
SELECT lesson_slug, source_id, chunk_index,
       prev_end_char,                                     -- where the previous chunk ended (inclusive)
       start_char, end_char,                              -- this chunk's position, derived by POSITION() in B2.build
       prev_end_char - start_char + 1 AS overlap_chars,   -- shared characters; <= 0 means touching or a gap
       end_char - start_char + 1      AS chunk_chars      -- actual length; under 1,500 when cut at a word boundary
FROM (SELECT lesson_slug, source_id, chunk_index, start_char, end_char,
             LAG(end_char) OVER (PARTITION BY lesson_slug ORDER BY chunk_index) AS prev_end_char
      FROM hw1_chunks_character
      WHERE included)
WHERE prev_end_char IS NOT NULL                           -- each lesson's first chunk has nothing to overlap
ORDER BY overlap_chars, lesson_slug, chunk_index          -- smallest overlap first; ties are deterministic
LIMIT 10;
-- @runbook:end B3.explore_smallest_overlap

-- Requirement 3: a pause in the recording is not a processing gap. For each pair of neighbouring CUE windows,
-- the cues between them (by index) are counted: if every cue between the two windows is an excluded cue (or there
-- are none), the time gap is a PAUSE in speech; if an included cue lies between them but in no window, it is a
-- PROCESSING_GAP. Expect 0 PROCESSING_GAP rows.
-- @runbook:begin B3.check_req3 role=CHECK expect=zero_rows purpose=[B.req3] Gaps between CUE windows that skip an included cue (processing gaps; expect 0 rows)
WITH pairs AS (
    SELECT lesson_slug, source_id, first_cue_index, start_second,
           LAG(last_cue_index) OVER (PARTITION BY lesson_slug ORDER BY chunk_index) AS prev_last_cue_index,
           LAG(end_second)     OVER (PARTITION BY lesson_slug ORDER BY chunk_index) AS prev_end_second
    FROM hw1_chunks_cue
)
SELECT p.lesson_slug, p.source_id, p.prev_last_cue_index, p.first_cue_index,
       ROUND(p.start_second - p.prev_end_second, 2) AS gap_seconds,
       COUNT_IF(c.included)                         AS included_cues_skipped
FROM pairs p
JOIN hw1_cues c ON c.lesson_slug = p.lesson_slug
               AND c.cue_index > p.prev_last_cue_index AND c.cue_index < p.first_cue_index
GROUP BY ALL
HAVING COUNT_IF(c.included) > 0;
-- @runbook:end B3.check_req3

-- The pauses themselves (information, not failures): gaps of more than 5 s between consecutive included cues,
-- with the words either side so you can see it is silence in the recording.
-- @runbook:begin B3.output_req3 role=OUTPUT purpose=[B.req3] Recording pauses over 5 s between consecutive included cues (not processing gaps)
SELECT lesson_slug, cue_index, ROUND(prev_cue_end, 2) AS pause_from, ROUND(cue_start, 2) AS pause_to,
       ROUND(cue_start - prev_cue_end, 2) AS pause_seconds,
       RIGHT(prev_cue_text, 60) AS words_before, LEFT(cue_text, 60) AS words_after
FROM (SELECT lesson_slug, cue_index, cue_start, cue_text,
             LAG(cue_end)  OVER (PARTITION BY lesson_slug ORDER BY cue_index) AS prev_cue_end,
             LAG(cue_text) OVER (PARTITION BY lesson_slug ORDER BY cue_index) AS prev_cue_text
      FROM hw1_cues WHERE included)
WHERE cue_start - prev_cue_end > 5
ORDER BY pause_seconds DESC;
-- @runbook:end B3.output_req3

-- ---------------------------------------------------------------------------------------------------------------
-- B4. Saved diagnostics for the write-up (tables, exported to CSV by the notebook):
--   hw1_b_diagnostics: per lesson, the assumption checks, exclusion counts and cue gap profile
--   hw1_b_lengths:     per method and lesson, window count and typical lengths (seconds and characters)
-- Rows per lesson are counted on the transcript table BEFORE flattening (after FLATTEN every transcript row repeats
-- once per cue). Gaps are measured between consecutive included cues only; a negative gap means overlapping cues.
-- @runbook:begin B4.build role=BUILD cost=none reads=hw1_assigned_lessons,atp524.lesson_transcripts,hw1_cues,hw1_chunks_character,hw1_chunks_cue writes=hw1_b_diagnostics,hw1_b_lengths purpose=[B.req4] Save diagnostics per lesson and lengths per method for the write-up
CREATE OR REPLACE TABLE hw1_b_diagnostics AS
WITH rows_per_lesson AS (
    SELECT a.lesson_slug, COUNT(t.lesson_slug) AS transcript_rows_per_lesson
    FROM hw1_assigned_lessons a
    LEFT JOIN atp524.lesson_transcripts t ON t.lesson_slug = a.lesson_slug
    GROUP BY a.lesson_slug
),
ordered AS (
    SELECT lesson_slug, cue_index, cue_start, cue_end, included, exclude_rule,
           LAG(cue_start) OVER (PARTITION BY lesson_slug ORDER BY cue_index) AS prev_start
    FROM hw1_cues
),
gaps AS (
    SELECT lesson_slug,
           cue_start - LAG(cue_end) OVER (PARTITION BY lesson_slug ORDER BY cue_index) AS gap_seconds
    FROM hw1_cues
    WHERE included
),
cue_stats AS (
    SELECT lesson_slug,
           COUNT(*)                                                  AS raw_cues,
           COUNT_IF(included)                                        AS included_cues,
           COUNT_IF(exclude_rule = 'README_FILTER')                  AS readme_filter_excluded,
           COUNT_IF(exclude_rule = 'HYGIENE_EMPTY_TEXT')             AS hygiene_excluded,
           COUNT_IF(cue_start < prev_start)                          AS out_of_order_cues
    FROM ordered
    GROUP BY lesson_slug
),
chunk_counts AS (
    SELECT lesson_slug,
           COUNT_IF(method = 'CUE')                         AS cue_windows,
           COUNT_IF(method = 'CHARACTER' AND included)      AS character_chunks,
           COUNT_IF(method = 'CHARACTER' AND NOT included)  AS character_excluded
    FROM (SELECT lesson_slug, method, included FROM hw1_chunks_character
          UNION ALL
          SELECT lesson_slug, method, TRUE FROM hw1_chunks_cue)
    GROUP BY lesson_slug
),
gap_stats AS (
    SELECT lesson_slug,
           COUNT_IF(gap_seconds < 0)                                 AS overlapping_cue_pairs,
           COUNT_IF(gap_seconds > 5)                                 AS pauses_over_5s,
           ROUND(MEDIAN(gap_seconds), 2)                             AS median_gap_seconds,
           ROUND(PERCENTILE_CONT(0.95) WITHIN GROUP (ORDER BY gap_seconds), 2) AS p95_gap_seconds,
           ROUND(MAX(gap_seconds), 2)                                AS max_gap_seconds
    FROM gaps
    GROUP BY lesson_slug
)
SELECT r.lesson_slug, r.transcript_rows_per_lesson,
       c.raw_cues, c.readme_filter_excluded, c.hygiene_excluded, c.included_cues, c.out_of_order_cues,
       g.overlapping_cue_pairs, g.pauses_over_5s, g.median_gap_seconds, g.p95_gap_seconds, g.max_gap_seconds,
       k.cue_windows, k.character_chunks, k.character_excluded,
       r.transcript_rows_per_lesson = 1 AS assumption_one_row_ok,
       c.out_of_order_cues = 0          AS assumption_order_ok
FROM rows_per_lesson r
LEFT JOIN cue_stats c ON c.lesson_slug = r.lesson_slug
LEFT JOIN gap_stats g ON g.lesson_slug = r.lesson_slug
LEFT JOIN chunk_counts k ON k.lesson_slug = r.lesson_slug;

CREATE OR REPLACE TABLE hw1_b_lengths AS
SELECT method, lesson_slug,
       COUNT(*)                                                                         AS windows,
       ROUND(MIN(end_second - start_second), 1)                                         AS min_seconds,
       ROUND(PERCENTILE_CONT(0.25) WITHIN GROUP (ORDER BY end_second - start_second), 1) AS p25_seconds,
       ROUND(MEDIAN(end_second - start_second), 1)                                      AS median_seconds,
       ROUND(PERCENTILE_CONT(0.75) WITHIN GROUP (ORDER BY end_second - start_second), 1) AS p75_seconds,
       ROUND(MAX(end_second - start_second), 1)                                         AS max_seconds,
       MIN(LENGTH(chunk_text))                                                          AS min_chars,
       ROUND(MEDIAN(LENGTH(chunk_text)))                                                AS median_chars,
       MAX(LENGTH(chunk_text))                                                          AS max_chars,
       ROUND(AVG(cue_count), 1)                                                         AS avg_cues_per_window
FROM hw1_chunks
GROUP BY method, lesson_slug;
-- @runbook:end B4.build

-- @runbook:begin B4.output role=OUTPUT purpose=[B.req4] Diagnostics per lesson, then window counts and typical lengths per method (exported as b_diagnostics.csv, b_lengths.csv)
SELECT * FROM hw1_b_diagnostics ORDER BY lesson_slug;

SELECT * FROM hw1_b_lengths ORDER BY method, lesson_slug;
-- @runbook:end B4.output

-- Requirement 4: explain every excluded row. One list for both methods, by rule.
-- @runbook:begin B4.output_exclusions role=OUTPUT purpose=[B.req4] Every excluded row with its rule and reason (README filter, hygiene, CHARACTER no-position); 0 rows means none
SELECT 'CUE input' AS corpus, exclude_rule AS rule, exclude_reason AS reason, lesson_slug,
       lesson_slug || ':cue_index:' || cue_index AS row_id, cue_start AS start_second, cue_end AS end_second,
       LEFT(cue_text, 100) AS text
FROM hw1_cues
WHERE NOT included
UNION ALL
SELECT 'CHARACTER', 'NO_POSITION', exclude_reason, lesson_slug, source_id, start_second, end_second, LEFT(chunk_text, 100)
FROM hw1_chunks_character
WHERE NOT included
ORDER BY corpus, lesson_slug, row_id;
-- @runbook:end B4.output_exclusions

-- Requirement 5: inspect the actual chunk lengths before retrieval: the 5 shortest and 5 longest per method.
-- @runbook:begin B4.output_req5 role=OUTPUT purpose=[B.req5] Shortest and longest 5 chunks per method, with start, end and text preview
SELECT method, length_rank, source_id, ROUND(start_second, 1) AS start_second, ROUND(end_second, 1) AS end_second,
       ROUND(end_second - start_second, 1) AS seconds, LENGTH(chunk_text) AS chars, cue_count, LEFT(chunk_text, 140) AS preview
FROM (SELECT *,
             IFF(ROW_NUMBER() OVER (PARTITION BY method ORDER BY end_second - start_second, source_id) <= 5, 'shortest',
                 IFF(ROW_NUMBER() OVER (PARTITION BY method ORDER BY end_second - start_second DESC, source_id) <= 5, 'longest', NULL)) AS length_rank
      FROM hw1_chunks)
WHERE length_rank IS NOT NULL
ORDER BY method, length_rank DESC, seconds;
-- @runbook:end B4.output_req5
