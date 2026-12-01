-- Homework 1, Part A: verify the Day 2 API transcripts for the two assigned lessons.
-- Runs in $hw1_schema (sql/runbook_config.sql). The lab's lesson_transcripts is read as atp524.lesson_transcripts;
-- nothing in the lab schema is written here. A.3 (ingest only if a transcript is missing) is a notebook cell
-- that reuses the lab's 03d section, because it must run in the lab schema.

-- A.2 Join the assigned lessons to the Day 2 transcripts. One row per assigned lesson, even if its transcript is
-- missing (LEFT JOIN), so a missing lesson shows up as MISSING instead of disappearing.
-- @runbook:begin A2.build role=BUILD cost=none reads=hw1_assigned_lessons,atp524.lesson_transcripts writes=hw1_transcript_inventory,fmt_ts purpose=[A.2] Transcript inventory: rows, run_id, fetched_at, cue_count, text length per assigned lesson
-- fmt_ts in the homework schema (same definition as the lab's sql/01_setup.sql), so homework SQL can call it
-- schema-relative and a restore into any database works. Seconds to a readable timestamp: 75.4 -> '1:15'.
CREATE OR REPLACE FUNCTION fmt_ts(seconds FLOAT)
RETURNS VARCHAR
AS
$$
    IFF(seconds >= 3600,
        FLOOR(seconds / 3600)::INT::VARCHAR || ':'
            || LPAD(FLOOR(MOD(seconds, 3600) / 60)::INT::VARCHAR, 2, '0'),
        FLOOR(seconds / 60)::INT::VARCHAR)
    || ':' || LPAD(FLOOR(MOD(seconds, 60))::INT::VARCHAR, 2, '0')
$$;

CREATE OR REPLACE TABLE hw1_transcript_inventory AS
SELECT lesson_slot, lesson_slug, transcript_rows, run_id, fetched_at, cue_count, transcript_chars, duration_seconds,
       CASE WHEN transcript_rows = 0                     THEN 'MISSING'
            WHEN COALESCE(transcript_chars, 0) = 0       THEN 'EMPTY_TEXT'
            WHEN COALESCE(cue_count, 0) = 0              THEN 'NO_CUES'
            ELSE 'READY' END AS status
FROM (
    SELECT a.lesson_slot, a.lesson_slug,
           COUNT(t.lesson_slug)                                        AS transcript_rows,
           -- if a lesson ever had two rows, the latest fetch is the one used everywhere (see B.assumption 1)
           MAX_BY(t.run_id, t.fetched_at)                              AS run_id,
           MAX(t.fetched_at)                                           AS fetched_at,
           MAX_BY(ARRAY_SIZE(t.transcript:cues), t.fetched_at)         AS cue_count,
           MAX_BY(LENGTH(TRIM(t.transcript_text)), t.fetched_at)       AS transcript_chars,
           MAX_BY(t.duration_seconds, t.fetched_at)                    AS duration_seconds
    FROM hw1_assigned_lessons a
    LEFT JOIN atp524.lesson_transcripts t ON t.lesson_slug = a.lesson_slug
    GROUP BY a.lesson_slot, a.lesson_slug
);
-- @runbook:end A2.build

-- Both assigned lessons must have full transcript text and a nonempty transcript:cues array. Expect 0 rows.
-- @runbook:begin A2.check role=CHECK expect=zero_rows purpose=[A.2] Both lessons have full text and nonempty cues (expect 0 rows)
SELECT lesson_slug, status, transcript_rows, transcript_chars, cue_count
FROM hw1_transcript_inventory
WHERE status <> 'READY';
-- @runbook:end A2.check

-- Redacted inventory for the submission: identifiers and counts only (no transcript text, no payloads, no keys).
-- @runbook:begin A2.output role=OUTPUT purpose=[A.2] Redacted inventory (exported as ingestion_inventory.csv)
SELECT lesson_slot, lesson_slug, run_id, fetched_at, cue_count, transcript_chars, ROUND(duration_seconds, 1) AS duration_seconds, status
FROM hw1_transcript_inventory
ORDER BY lesson_slot;
-- @runbook:end A2.output

