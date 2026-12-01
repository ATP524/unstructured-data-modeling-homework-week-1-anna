create or replace view HW1_ASSIGNED_LESSONS(
	LESSON_SLOT,
	LESSON_SLUG
) as
SELECT column1::NUMBER AS lesson_slot, TRIM(column2::VARCHAR) AS lesson_slug
FROM VALUES
    (1, 'unstructureddatamodelingonsnowflakeday1lecture-nov26'),
    (2, 'unstructureddatamodelingonsnowflakeday1lab-nov26');

create or replace view HW1_CHUNKS(
	SOURCE_ID,
	METHOD,
	LESSON_SLUG,
	CHUNK_INDEX,
	START_SECOND,
	END_SECOND,
	CUE_COUNT,
	CHUNK_TEXT
) as
SELECT source_id, method, lesson_slug, chunk_index, start_second, end_second, cue_count, chunk_text
FROM hw1_chunks_character
WHERE included
UNION ALL
SELECT source_id, method, lesson_slug, chunk_index, start_second, end_second, cue_count, chunk_text
FROM hw1_chunks_cue;

create or replace view HW1_QUESTIONS(
	QUESTION_ID,
	QUESTION_TEXT,
	IS_SCORED
) as
SELECT column1::VARCHAR AS question_id, TRIM(column2::VARCHAR) AS question_text,
       column3::BOOLEAN AS is_scored
FROM VALUES
    ('Q1', 'Why convert a video to MP3 before sending it for transcription?', TRUE),
    ('Q2', 'What share of all data is estimated to be unstructured?', TRUE),
    ('Q3', 'When is an ARRAY a good choice for modeling data in Snowflake?', TRUE),
    ('Q4', 'Which data types does the lecture say compress best in Snowflake?', TRUE),
    ('Q5', 'What three AI_PARSE_DOCUMENT modes does the lecture describe?', TRUE),
    ('Q6', 'How can you build a ground-truth dataset to check whether AI extraction is correct?', TRUE),
    ('Q7', 'How do I connect the Day 1 lab GitHub repository in Snowflake Workspaces?', TRUE),
    ('Q8', 'Which three financial metrics does the Day 1 lab extract first?', TRUE),
    ('U1', 'What is the parking policy at the DataExpert office?', FALSE);

create or replace view RETRIEVAL_SCORES_HISTORY(
	RUN_ID,
	RECORDED_AT,
	LABEL,
	METHOD,
	QUESTIONS,
	HIT_AT_1,
	HIT_AT_5,
	MRR_AT_10,
	RECALL_AT_10,
	NDCG_AT_10,
	EVAL_FINGERPRINT
) as
               SELECT run_id, MIN(recorded_at) AS recorded_at, label, method,
                      COUNT(*) AS questions,
                      ROUND(COUNT_IF(first_relevant_rank = 1) / COUNT(*), 3) AS hit_at_1,
                      ROUND(COUNT_IF(first_relevant_rank <= 5) / COUNT(*), 3) AS hit_at_5,
                      ROUND(AVG(COALESCE(1 / first_relevant_rank, 0)), 3) AS mrr_at_10,
                      ROUND(AVG(recall_at_10), 3) AS recall_at_10,
                      ROUND(AVG(ndcg_at_10), 3) AS ndcg_at_10,
                      ANY_VALUE(eval_fingerprint) AS eval_fingerprint
               FROM retrieval_question_scores_history
               WHERE method <> 'ANSWER' AND answerable
               GROUP BY run_id, label, method;
