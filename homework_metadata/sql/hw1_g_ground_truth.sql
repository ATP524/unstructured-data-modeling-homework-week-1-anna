-- Homework 1, D.0: blind ground truth (original Part D scoring), built BEFORE any ranking exists.
-- Process, every step saved in a table so it can be reviewed and exported:
--   1. hw1_gt_search_terms   the words searched for each question, and why (written before looking at any cue)
--   2. hw1_gt_evidence_hits  every included cue matching a term, with the 2 cues before and after as context
--   3. hw1_gt_labels         proposed evidence intervals (cue index ranges) with the rationale and the hit they came
--                            from; status PROPOSED until the reviewer sets CONFIRMED (or edits / REJECTED)
--   4. hw1_ground_truth      confirmed labels with seconds derived from hw1_cues, never typed by hand
-- Retrieval (C2) is gated on step G1's checks: every Q1-Q8 needs a CONFIRMED interval whose evidence phrase is found
-- in its cues. U1 gets no interval (unsupported question).

-- @runbook:begin G1.build_terms role=BUILD cost=none writes=hw1_gt_search_terms purpose=[D.0 step 1] Search terms per question and why they were chosen (from the question wording only)
CREATE OR REPLACE TABLE hw1_gt_search_terms AS
SELECT column1::VARCHAR AS question_id, column2::VARCHAR AS term, column3::VARCHAR AS why
FROM VALUES
    ('Q1', 'mp3',             'the question names the format'),
    ('Q1', 'transcri',        'transcribe / transcription / transcript'),
    ('Q1', 'audio',           'MP3 is audio; the reason is likely about the audio track'),
    ('Q2', 'unstructured',    'the question asks about unstructured data'),
    ('Q2', 'percent',         'a share is usually said as a percent'),
    ('Q2', '%',               'a share may be transcribed with a % sign'),
    ('Q3', 'array',           'the question names ARRAY'),
    ('Q4', 'compress',        'compress / compression'),
    ('Q5', 'parse',           'AI_PARSE_DOCUMENT is transcribed as words, e.g. "parse document"'),
    ('Q5', 'layout',          'LAYOUT is one AI_PARSE_DOCUMENT mode'),
    ('Q5', 'ocr',             'OCR is one AI_PARSE_DOCUMENT mode'),
    ('Q6', 'ground truth',    'the question names a ground-truth dataset'),
    ('Q6', 'synthetic',       'a ground truth for extraction is often synthetic data'),
    ('Q7', 'github',          'the question names GitHub'),
    ('Q7', 'repo',            'repository / repo'),
    ('Q7', 'workspace',       'Snowflake Workspaces'),
    ('Q8', 'metric',          'the question asks for metrics'),
    ('Q8', 'revenue',         'a likely first financial metric'),
    ('Q8', 'net income',      'a likely financial metric'),
    ('Q8', 'financial',       'the question says financial');
-- @runbook:end G1.build_terms

-- Every included cue that contains a term (case-insensitive), with its neighbours, so a label can be chosen by
-- reading the context. Searched in both assigned lessons for every question: the question does not say which lesson.
-- @runbook:begin G1.build_hits role=BUILD cost=none reads=hw1_cues,hw1_gt_search_terms writes=hw1_gt_evidence_hits purpose=[D.0 step 2] Every cue matching a search term, with 2 cues of context either side
CREATE OR REPLACE TABLE hw1_gt_evidence_hits AS
WITH inc AS (
    SELECT lesson_slug, cue_index, cue_start, cue_end, cue_text,
           LAG(cue_text, 2)  OVER (PARTITION BY lesson_slug ORDER BY cue_index) AS before_2,
           LAG(cue_text, 1)  OVER (PARTITION BY lesson_slug ORDER BY cue_index) AS before_1,
           LEAD(cue_text, 1) OVER (PARTITION BY lesson_slug ORDER BY cue_index) AS after_1,
           LEAD(cue_text, 2) OVER (PARTITION BY lesson_slug ORDER BY cue_index) AS after_2
    FROM hw1_cues
    WHERE included
)
SELECT s.question_id, s.term, i.lesson_slug, i.cue_index, i.cue_start, i.cue_end, i.cue_text,
       CONCAT_WS(' ', COALESCE(i.before_2, ''), COALESCE(i.before_1, ''), '[[', i.cue_text, ']]',
                 COALESCE(i.after_1, ''), COALESCE(i.after_2, '')) AS context
FROM hw1_gt_search_terms s
JOIN inc i ON CONTAINS(LOWER(i.cue_text), LOWER(s.term));
-- @runbook:end G1.build_hits

-- @runbook:begin G1.output_hits role=OUTPUT purpose=[D.0 step 2] Hits per question, term and lesson (how much evidence each search found)
SELECT question_id, term, lesson_slug, COUNT(*) AS cues_matched, MIN(cue_index) AS first_cue, MAX(cue_index) AS last_cue
FROM hw1_gt_evidence_hits
GROUP BY ALL
ORDER BY question_id, term, lesson_slug;
-- @runbook:end G1.output_hits

-- Step 3. Proposed evidence intervals, as inclusive cue index ranges in hw1_cues (seconds are derived in step 5).
-- How each was chosen: the hits above (hw1_gt_evidence_hits) were read in context; the range is the shortest run of
-- consecutive cues where the speaker states the answer. A question gets more than one interval (interval_id) when the
-- lessons answer it in more than one place; any of them counts as a hit in D1.
-- REVIEW (you): for each row set status = 'CONFIRMED' (accept as is), edit cue_index_from / cue_index_to and then
-- CONFIRM, or set 'REJECTED'; put your initials and reason in reviewer_note. Rerun the D.0 cells afterwards.
-- evidence_phrase must appear in the range's cue text (case-insensitive); G1.check_labels verifies it.
-- @runbook:begin G1.build_labels role=BUILD cost=none writes=hw1_gt_labels purpose=[D.0 step 3-4] Proposed intervals (cue index ranges) with rationale; reviewer sets status and note
CREATE OR REPLACE TABLE hw1_gt_labels AS
SELECT column1::VARCHAR  AS question_id,
       column2::NUMBER   AS interval_id,
       column3::VARCHAR  AS lesson_slug,
       column4::NUMBER   AS cue_index_from,
       column5::NUMBER   AS cue_index_to,
       column6::VARCHAR  AS evidence_phrase,
       column7::VARCHAR  AS rationale,
       column8::VARCHAR  AS status,           -- PROPOSED | CONFIRMED | REJECTED
       column9::VARCHAR  AS proposed_by,
       column10::VARCHAR AS reviewer_note
FROM VALUES
    ('Q1', 1, 'unstructureddatamodelingonsnowflakeday1lecture-nov26', 299, 305, 'turn it into an MP3',
     'Hits for mp3/audio/transcri cluster at cues 299-305: a video has an image part and an audio part; the audio part is easy, turn it into an MP3, then get the transcripts. Ends where he moves on to checking transcript quality.',
     'CONFIRMED', 'CoCo', 'ATP (2026-11-26): Confirmed cues 299-305; explains splitting audio into MP3 to simplify transcription before quality checks.'),
    ('Q2', 1, 'unstructureddatamodelingonsnowflakeday1lecture-nov26', 229, 234, '85% of all',
     'The % hits at 90-92 are about smartphones (distractor). Cues 229-234 give the share: 85% of all data is text, video and audio (unstructured), 12% semi-structured, 3% structured.',
     'CONFIRMED', 'CoCo', 'ATP (2026-11-26): Confirmed cues 229-234; directly states 85% of all data is unstructured (text, video, audio).'),
    ('Q3', 1, 'unstructureddatamodelingonsnowflakeday1lecture-nov26', 693, 702, 'array is for ordinal data',
     'Cue 693 opens "when to use array"; 694-702 answer it: arrays are for ordinal data (document pages, calendar positions, rankings), and the position itself can be data.',
     'CONFIRMED', 'CoCo', 'ATP (2026-11-26): Confirmed cues 693-702; covers ordinal data use cases and using array position as data.'),
    ('Q4', 1, 'unstructureddatamodelingonsnowflakeday1lecture-nov26', 886, 890, 'compression hierarchy',
     'The direct answer: there is a compression hierarchy; structured objects are better than maps, which are better than semi-structured objects, which are better than variant.',
     'CONFIRMED', 'CoCo', 'ATP (2026-11-26): Confirmed cues 886-890; gives the complete compression hierarchy (structured > maps > semi-structured > variant).'),
    ('Q4', 2, 'unstructureddatamodelingonsnowflakeday1lecture-nov26', 764, 766, 'compresses better',
     'Second statement of the same answer: semi-structured is more flexible but compresses worse; structured compresses better.',
     'CONFIRMED', 'CoCo', 'ATP (2026-11-26): Confirmed cues 764-766; states the core trade-off that structured types compress better than semi-structured.'),
    ('Q4', 3, 'unstructureddatamodelingonsnowflakeday1lecture-nov26', 873, 879, 'Maps compress better',
     'Part of the hierarchy: maps compress better than semi-structured objects when all values share one data type. Kept as an accepted interval because it names data types; the reviewer may reject it as partial.',
     'REJECTED', 'CoCo', 'ATP (2026-11-26): Rejected as partial; only compares maps vs. semi-structured objects without naming structured types as best.'),
    ('Q5', 1, 'unstructureddatamodelingonsnowflakeday1lecture-nov26', 432, 455, '3 options OCR',
     'Cue 432: with AI parse document there are basically 3 options, OCR first; 443 layout; 449-455 agentic. The range covers all three modes.',
     'CONFIRMED', 'CoCo', 'ATP (2026-11-26): Confirmed cues 432-455; covers all three AI_PARSE_DOCUMENT modes (OCR, layout, and Agentic).'),
    ('Q6', 1, 'unstructureddatamodelingonsnowflakeday1lecture-nov26', 497, 504, 'ground truth to',
     'Lecture: evaluations need a ground truth to compare to; generate a ground truth from a document, then compare it with the AI result.',
     'CONFIRMED', 'CoCo', 'ATP (2026-11-26): cues 505-510; speaker pivots to complaining about manual PDF review, so 497-504 is the exact boundary for core workflow'),
    ('Q6', 2, 'unstructureddatamodelingonsnowflakeday1lecture-nov26', 592, 600, 'synthetic data generation',
     'Lecture: the SEC has ground truth for the annual-report data, and another way is synthetic data generation, going from the structured results you want back to documents.',
     'CONFIRMED', 'CoCo', 'ATP (2026-11-26): Extended start to 592 to capture full SEC ground-truth clause alongside synthetic data generation (592-600)'),
    ('Q6', 3, 'unstructureddatamodelingonsnowflakeday1lab-nov26', 148, 153, 'synthetic ground truth',
     'Lab: SEC facts are the ground truth, and the synthetic ground truth is generated from the fixtures. Same answer shown in the lab; the reviewer may keep only the lecture intervals.',
     'REJECTED', 'CoCo', 'ATP (2026-11-26): Rejected; lab table walkthrough (146-158) rather than conceptual explanation of how to build ground truth.'),
    ('Q7', 1, 'unstructureddatamodelingonsnowflakeday1lab-nov26', 11, 26, 'GitHub link',
     'Lab walk-through: go to Workspaces, plus, add a Git workspace (transcribed "get workspace"), paste the GitHub link, API integration and credential secret, create; now we have a repo.',
     'CONFIRMED', 'CoCo', 'ATP (2026-11-26): Confirmed cues 11-26; captures the complete step-by-step GitHub workspace connection walkthrough.'),
    ('Q8', 1, 'unstructureddatamodelingonsnowflakeday1lab-nov26', 630, 633, '3 values here assets revenue',
     'The metric catalog at 167-181 lists about 10 metrics (distractor). The first extraction looks at exactly 3: assets, revenue and EPS diluted, "and nothing else".',
     'CONFIRMED', 'CoCo', 'ATP (2026-11-26): Confirmed cues 630-633; explicitly names the three initial extracted metrics (assets, revenue, EPS diluted).');
-- @runbook:end G1.build_labels

-- Step 5. Seconds from the cues themselves: interval_start = first cue start, interval_end = last cue end.
-- @runbook:begin G1.build_truth role=BUILD cost=none reads=hw1_cues writes=hw1_ground_truth purpose=[D.0 step 5] Interval seconds derived from hw1_cues; evidence text kept for review
CREATE OR REPLACE TABLE hw1_ground_truth AS
SELECT l.question_id, l.interval_id, l.lesson_slug, l.cue_index_from, l.cue_index_to,
       MIN_BY(c.cue_start, c.cue_index)                                   AS interval_start,
       MAX_BY(c.cue_end, c.cue_index)                                     AS interval_end,
       COUNT(c.cue_index)                                                 AS cues,
       LISTAGG(c.cue_text, ' ') WITHIN GROUP (ORDER BY c.cue_index)       AS evidence_text,
       CONTAINS(LOWER(LISTAGG(c.cue_text, ' ') WITHIN GROUP (ORDER BY c.cue_index)), LOWER(l.evidence_phrase)) AS phrase_found,
       l.evidence_phrase, l.rationale, l.status, l.proposed_by, l.reviewer_note
FROM hw1_gt_labels l
LEFT JOIN hw1_cues c ON c.lesson_slug = l.lesson_slug AND c.cue_index BETWEEN l.cue_index_from AND l.cue_index_to AND c.included
GROUP BY l.question_id, l.interval_id, l.lesson_slug, l.cue_index_from, l.cue_index_to,
         l.evidence_phrase, l.rationale, l.status, l.proposed_by, l.reviewer_note;
-- @runbook:end G1.build_truth

-- Validation (expect 0 rows each): 1. ranges that are reversed or not fully inside the lesson's included cues;
-- 2. evidence phrases not found in their cues; 3. a scored question with no interval, or an interval for U1;
-- 4. a status that is not PROPOSED, CONFIRMED or REJECTED.
-- @runbook:begin G1.check_labels role=CHECK expect=zero_rows,zero_rows,zero_rows,zero_rows purpose=[D.0 step 5] Label validation: valid ranges, phrase found, Q1-Q8 covered and U1 not, valid status (expect 0 rows each)
SELECT question_id, interval_id, lesson_slug, cue_index_from, cue_index_to, cues
FROM hw1_ground_truth
WHERE cue_index_from > cue_index_to OR cues <> cue_index_to - cue_index_from + 1;

SELECT question_id, interval_id, evidence_phrase, LEFT(evidence_text, 200) AS evidence_text
FROM hw1_ground_truth
WHERE NOT phrase_found;

SELECT q.question_id, q.is_scored, COUNT(g.question_id) AS intervals
FROM hw1_questions q
LEFT JOIN hw1_ground_truth g ON g.question_id = q.question_id AND g.status <> 'REJECTED'
GROUP BY q.question_id, q.is_scored
HAVING (q.is_scored AND COUNT(g.question_id) = 0) OR (NOT q.is_scored AND COUNT(g.question_id) > 0);

SELECT question_id, interval_id, status
FROM hw1_ground_truth
WHERE status NOT IN ('PROPOSED', 'CONFIRMED', 'REJECTED');
-- @runbook:end G1.check_labels

-- The review sheet: every label with its seconds, full evidence text, rationale and status; then the retrieval gate.
-- @runbook:begin G1.output_review role=OUTPUT purpose=[D.0 step 4] Review sheet: proposed intervals with seconds, evidence text and status; retrieval gate
SELECT g.question_id, q.question_text, g.interval_id, SPLIT_PART(g.lesson_slug, 'day1', 2) AS lesson,
       g.cue_index_from || '-' || g.cue_index_to AS cues, ROUND(g.interval_start, 1) AS start_s, ROUND(g.interval_end, 1) AS end_s,
       ROUND(g.interval_end - g.interval_start, 1) AS seconds, g.evidence_phrase, g.phrase_found,
       g.evidence_text, g.rationale, g.status, g.reviewer_note
FROM hw1_ground_truth g
JOIN hw1_questions q ON q.question_id = g.question_id
ORDER BY g.question_id, g.interval_id;

SELECT COUNT_IF(status = 'CONFIRMED') AS confirmed, COUNT_IF(status = 'PROPOSED') AS awaiting_review,
       COUNT_IF(status = 'REJECTED') AS rejected,
       COUNT(DISTINCT IFF(status = 'CONFIRMED', question_id, NULL)) AS questions_confirmed,
       IFF(COUNT(DISTINCT IFF(status = 'CONFIRMED', question_id, NULL)) = 8, 'READY: retrieval (C2) may run',
           'BLOCKED: confirm at least one interval for each of Q1-Q8') AS retrieval_gate
FROM hw1_ground_truth;
-- @runbook:end G1.output_review

-- ---------------------------------------------------------------------------------------------------------------
-- Manual review queries (D.0 step 4). The reviewer's own checks, kept exactly as written and run during the
-- 2026-11-26 review. They are EXPLORE sections: never run by a build, so editing the literals below (lesson, cue range,
-- question) changes no fingerprint. Run them from a worksheet in schema ATP524_HW1, or from the notebook cells
-- "[D.0 step 4] Manual review: ..." which show the current literals.
-- @runbook:begin G1.explore_cues role=EXPLORE cost=none purpose=[D.0 step 4] Manual review 1: read the full cue list of one lesson for a cue range (like the lab's 04a)
--ATP note: Validation process of reviewing result from AI, and checking if it needs Edits or if Confirmed; 
--Step 1 Full cue list for one lesson (like 04a in sstep 04 of lab)
SELECT cue_index,  fmt_ts(ROUND(cue_start, 1)) AS start_s, fmt_ts(ROUND(cue_end, 1)) AS end_s, cue_text
FROM hw1_cues
WHERE 
lesson_slug = 'unstructureddatamodelingonsnowflakeday1lecture-nov26'   -- or ...day1lab-nov26
--lesson_slug = 'unstructureddatamodelingonsnowflakeday1lab-nov26'
  AND cue_index BETWEEN 873 AND 879                                         -- the part I want to read
ORDER BY cue_index;
-- @runbook:end G1.explore_cues

-- @runbook:begin G1.explore_interval role=EXPLORE cost=none purpose=[D.0 step 4] Manual review 2: one question's intervals with 5 cues of context either side; >> marks cues inside the interval
/*
--ATP Note: Step 2 Check one proposed interval in context. 
-- For each of AI proposed intervals for a question, this shows its cues plus 5 cues either side. Rows marked >> are inside the proposed range, so I can see whether the range starts and ends where the answer does.
*/
SELECT g.question_id, g.interval_id, g.status, c.lesson_slug, c.cue_index,
       c.cue_start, c.cue_end,
       IFF(c.cue_index BETWEEN g.cue_index_from AND g.cue_index_to, '>>', '') AS in_interval,
       c.cue_text
FROM hw1_ground_truth g
JOIN hw1_cues c
  ON c.lesson_slug = g.lesson_slug
 AND c.cue_index BETWEEN g.cue_index_from - 5 AND g.cue_index_to + 5
WHERE g.question_id = 'Q4'          -- change to Q2 ... Q8
ORDER BY g.interval_id, c.cue_index;
-- @runbook:end G1.explore_interval
