-- Homework 1, Part E: cited answers with AI_COMPLETE, quote verification, and the U1 abstention test.
-- Workflow, identical for the supported question and U1:
--   1. sources: the top 3 retrieved chunks for the question with the same retrieval as Part C (same embeddings,
--      cosine, tie-break source_id, top 3, method $hw1_answer_method). For the scored question they are read from the
--      saved hw1_ranked_results; U1 is not in that export, so its top 3 are computed the same way and saved here.
--   2. AI_COMPLETE ($hw1_answer_model, temperature 0, JSON schema) returns answer, quote and source_id.
--   3. The quote is verified against the cited source's text in tiers, and a mismatch is recorded, never passed:
--        EXACT                substring of the source text as stored
--        NORMALIZED_WS_CASE   substring after lower-casing and collapsing whitespace in both
--        NORMALIZED_PUNCT     substring after also removing punctuation (spoken transcripts have little of it;
--                             models often add commas or expand ellipses)
--        MISMATCH / NO_QUOTE  otherwise; both strings are kept so the difference can be read
--   4. Lesson and jump point come from the retrieved Snowflake row of the cited source_id, never from the model.
--   5. U1 must say exactly: I could not find that in the assigned transcripts.
-- Prompt history (each attempt's output is kept in its own table):
--   attempt 1 (CUE sources): Q5 abstained, answer split across cue:0026 / cue:0027     -> hw1_answer_runs_attempt1
--   attempt 2 (CHARACTER):   Q5 answered, but the quote joined 3 non-adjacent sentences -> hw1_answer_runs_attempt2 (MISMATCH)
--   attempt 3 (CHARACTER):   prompt requires one contiguous passage, copied exactly      -> hw1_answer_runs

-- @runbook:begin E1.build role=BUILD cost=ai reads=hw1_ranked_results,hw1_chunks,hw1_chunk_embeddings,hw1_question_embeddings,hw1_questions writes=hw1_answer_context,hw1_answer_runs config=hw1_answer_model,hw1_answer_question,hw1_answer_method,hw1_top_k purpose=[E.answer + E.U1] Saved sources, AI_COMPLETE cited answer, tiered quote check, jump from the row, U1 abstention
CREATE OR REPLACE TABLE hw1_answer_context AS
SELECT r.question_id, r.method, r.rank, r.source_id, r.lesson_slug, r.start_second, r.end_second, r.jump_second,
       r.score, c.chunk_text, 'saved hw1_ranked_results (Part C export)' AS retrieved_from
FROM hw1_ranked_results r
JOIN hw1_chunks c ON c.source_id = r.source_id
WHERE r.question_id = $hw1_answer_question AND r.method = $hw1_answer_method
UNION ALL
SELECT question_id, method, rank, source_id, lesson_slug, start_second, end_second, jump_second, score, chunk_text,
       'same retrieval as Part C, run for U1 (not in the ranking export)'
FROM (
    SELECT qe.question_id, c.method, c.source_id, c.lesson_slug,
           ROUND(c.start_second, 1) AS start_second, ROUND(c.end_second, 1) AS end_second,
           ROUND(c.start_second, 1) AS jump_second, c.chunk_text,
           VECTOR_COSINE_SIMILARITY(e.embedding, qe.embedding) AS score,
           ROW_NUMBER() OVER (ORDER BY VECTOR_COSINE_SIMILARITY(e.embedding, qe.embedding) DESC, c.source_id) AS rank
    FROM hw1_question_embeddings qe
    JOIN hw1_chunk_embeddings e ON e.method = $hw1_answer_method
    JOIN hw1_chunks c ON c.source_id = e.source_id
    WHERE qe.question_id = 'U1'
    QUALIFY rank <= $hw1_top_k
);

CREATE OR REPLACE TABLE hw1_answer_runs AS
WITH ctx AS (
    SELECT question_id,
           LISTAGG('[source_id: ' || source_id || ']\n' || chunk_text, '\n\n') WITHIN GROUP (ORDER BY rank) AS sources_text,
           ARRAY_AGG(source_id) WITHIN GROUP (ORDER BY rank) AS source_ids
    FROM hw1_answer_context
    GROUP BY question_id
),
gen AS (
    SELECT x.question_id, q.question_text, x.sources_text, x.source_ids,
           AI_COMPLETE(
               model => $hw1_answer_model,
               prompt => 'You answer questions about a recorded lesson using ONLY the transcript sources below.\n'
                      || 'Return JSON with: answer (one or two sentences), quote, and source_id.\n'
                      || 'quote must be ONE contiguous passage copied character for character from ONE source: at most 40 words, '
                      || 'no ellipses, no added punctuation, and never join sentences that are not next to each other in the source. '
                      || 'If the evidence is spread out, quote the single passage that best supports the answer.\n'
                      || 'source_id is the id of that source, exactly as shown.\n'
                      || 'If the sources do not support an answer, set answer to exactly: '
                      || 'I could not find that in the assigned transcripts.\n'
                      || 'and set quote and source_id to empty strings.\n\n'
                      || 'Question: ' || q.question_text || '\n\nSources:\n' || x.sources_text,
               model_parameters => {'temperature': 0},
               response_format => {'type': 'json', 'schema': {'type': 'object',
                   'properties': {'answer': {'type': 'string'}, 'quote': {'type': 'string'}, 'source_id': {'type': 'string'}},
                   'required': ['answer', 'quote', 'source_id']}}) AS response
    FROM ctx x
    JOIN hw1_questions q ON q.question_id = x.question_id
),
parsed AS (
    SELECT g.*,
           TRIM(g.response:answer::VARCHAR)    AS answer,
           TRIM(g.response:quote::VARCHAR)     AS quote,
           TRIM(g.response:source_id::VARCHAR) AS cited_source_id
    FROM gen g
)
SELECT p.question_id, p.question_text, $hw1_answer_model AS answer_model, $hw1_answer_method AS retrieval_method,
       $runbook_run_id AS run_id, CURRENT_TIMESTAMP() AS answered_at,
       p.answer, p.quote, p.cited_source_id, p.source_ids AS retrieved_source_ids,
       ARRAY_CONTAINS(p.cited_source_id::VARIANT, p.source_ids) AS cited_source_was_retrieved,
       CASE
           WHEN COALESCE(p.quote, '') = '' THEN 'NO_QUOTE'
           WHEN CONTAINS(c.chunk_text, p.quote) THEN 'EXACT'
           WHEN CONTAINS(REGEXP_REPLACE(LOWER(c.chunk_text), '\\s+', ' '), REGEXP_REPLACE(LOWER(p.quote), '\\s+', ' '))
               THEN 'NORMALIZED_WS_CASE'
           WHEN CONTAINS(TRIM(REGEXP_REPLACE(REGEXP_REPLACE(LOWER(c.chunk_text), '[^a-z0-9 ]', ' '), '\\s+', ' ')),
                         TRIM(REGEXP_REPLACE(REGEXP_REPLACE(LOWER(p.quote), '[^a-z0-9 ]', ' '), '\\s+', ' ')))
               THEN 'NORMALIZED_PUNCT'
           ELSE 'MISMATCH'
       END AS quote_check,
       c.lesson_slug           AS cited_lesson_slug,      -- from the retrieved row, not the model
       c.jump_second           AS cited_jump_second,
       fmt_ts(c.jump_second) AS cited_jump,
       LEFT(c.chunk_text, 600) AS cited_source_text,      -- kept so a MISMATCH can be read side by side
       p.answer = 'I could not find that in the assigned transcripts.' AS abstained,
       p.sources_text          AS retrieved_context,
       p.response              AS raw_response
FROM parsed p
LEFT JOIN hw1_answer_context c ON c.question_id = p.question_id AND c.source_id = p.cited_source_id;
-- @runbook:end E1.build

-- Expect 0 rows each: 1. the supported answer's quote is not verified (MISMATCH or NO_QUOTE), its cited source was not
-- retrieved, or it abstained; 2. U1 did not abstain with the exact sentence.
-- @runbook:begin E1.check role=CHECK cost=none expect=zero_rows,zero_rows purpose=[E.answer + E.U1] Supported answer: quote verified, cited source retrieved, not abstained; U1: abstained exactly (expect 0 rows each)
SELECT question_id, quote_check, cited_source_was_retrieved, abstained, quote, cited_source_id
FROM hw1_answer_runs
WHERE question_id <> 'U1'
  AND (quote_check IN ('MISMATCH', 'NO_QUOTE') OR NOT COALESCE(cited_source_was_retrieved, FALSE) OR abstained);

SELECT question_id, answer, abstained
FROM hw1_answer_runs
WHERE question_id = 'U1' AND NOT abstained;
-- @runbook:end E1.check

-- @runbook:begin E1.output role=OUTPUT purpose=[E.answer + E.U1] Both answer runs (answer, quote check, lesson and timestamp from the row, abstained), then the retrieved context used
SELECT question_id, question_text, answer, quote, quote_check, cited_source_id, cited_source_was_retrieved,
       cited_lesson_slug, cited_jump, cited_jump_second, abstained, answer_model, retrieval_method
FROM hw1_answer_runs
ORDER BY question_id = 'U1', question_id;

SELECT question_id, rank, source_id, lesson_slug, fmt_ts(jump_second) AS jump, ROUND(score, 4) AS score,
       retrieved_from, chunk_text
FROM hw1_answer_context
ORDER BY question_id = 'U1', question_id, rank;
-- @runbook:end E1.output
