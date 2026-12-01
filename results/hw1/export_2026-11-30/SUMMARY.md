# HW1 "Find the Moment": exported 2026-11-30

Source `BOOTCAMP.ATP524_HW1` (reads `BOOTCAMP.ATP524.LESSON_TRANSCRIPTS`). Contains 33 tables, 4 views and 1 function(s), plus the 2 assigned lesson transcripts.
Compares two chunkings of the same two lessons (CHARACTER: 1,500 characters / 200 overlap with estimated times; CUE: 40 s windows of the API's timed cues) on 8 scored questions, scored against blind, reviewer-confirmed evidence intervals.

## 1. Scores (original Part D)
| method | questions_hit | scored_questions | hit_at_3 | paired_n | paired_median_jump_error_seconds | searches_ok | searches_failed |
| --- | --- | --- | --- | --- | --- | --- | --- |
| CHARACTER | 7 | 8 | 0.875 | 6 | 26.5 | 8 | 0 |
| CUE | 6 | 8 | 0.75 | 6 | 20.7 | 8 | 0 |

## 2. Every question and method
| question_id | method | hit_at_3 | best_rank | best_source | jump_second | interval_start | interval_end | jump_error_seconds |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Q1 | CHARACTER | HIT | 2.0 | char:0010 | 740.7 | 740.8 | 758.8 | 0.1 |
| Q1 | CUE | HIT | 2.0 | cue:0018 | 720.3 | 740.8 | 758.8 | 20.5 |
| Q2 | CHARACTER | HIT | 1.0 | char:0007 | 518.7 | 544.6 | 562.9 | 25.9 |
| Q2 | CUE | HIT | 1.0 | cue:0013 | 523.7 | 544.6 | 562.9 | 20.9 |
| Q3 | CHARACTER | HIT | 1.0 | char:0023 | 1704.2 | 1704.2 | 1738.4 | 0.0 |
| Q3 | CUE | HIT | 3.0 | cue:0042 | 1681.7 | 1704.2 | 1738.4 | 22.5 |
| Q4 | CHARACTER | HIT | 3.0 | char:0029 | 2148.6 | 2187.6 | 2196.7 | 39.0 |
| Q4 | CUE | HIT | 3.0 | cue:0047 | 1884.5 | 1884.5 | 1892.8 | 0.0 |
| Q5 | CHARACTER | HIT | 1.0 | char:0014 | 1036.2 | 1066.1 | 1126.0 | 29.9 |
| Q5 | CUE | HIT | 1.0 | cue:0026 | 1040.2 | 1066.1 | 1126.0 | 25.9 |
| Q6 | CHARACTER | HIT | 2.0 | char:0019 | 1406.6 | 1450.0 | 1474.7 | 43.4 |
| Q6 | CUE | MISS |  |  |  |  |  |  |
| Q7 | CHARACTER | HIT | 1.0 | char:0000 | 0.0 | 27.0 | 74.5 | 27.0 |
| Q7 | CUE | HIT | 1.0 | cue:0001 | 45.9 | 27.0 | 74.5 | 0.0 |
| Q8 | CHARACTER | MISS |  |  |  |  |  |  |
| Q8 | CUE | MISS |  |  |  |  |  |  |

## 3. Ground truth (blind, reviewer-confirmed cue ranges)
| question_id | interval_id | lesson | cues | start_s | end_s | status | reviewer_note |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Q1 | 1 | lecture-nov26 | 299-305 | 740.8 | 758.8 | CONFIRMED | ATP (2026-11-26): Confirmed cues 299-305; explains splitting audio into MP3 to simplify transcription before quality checks. |
| Q2 | 1 | lecture-nov26 | 229-234 | 544.6 | 562.9 | CONFIRMED | ATP (2026-11-26): Confirmed cues 229-234; directly states 85% of all data is unstructured (text, video, audio). |
| Q3 | 1 | lecture-nov26 | 693-702 | 1704.2 | 1738.4 | CONFIRMED | ATP (2026-11-26): Confirmed cues 693-702; covers ordinal data use cases and using array position as data. |
| Q4 | 1 | lecture-nov26 | 886-890 | 2187.6 | 2196.7 | CONFIRMED | ATP (2026-11-26): Confirmed cues 886-890; gives the complete compression hierarchy (structured > maps > semi-structured > variant). |
| Q4 | 2 | lecture-nov26 | 764-766 | 1884.5 | 1892.8 | CONFIRMED | ATP (2026-11-26): Confirmed cues 764-766; states the core trade-off that structured types compress better than semi-structured. |
| Q4 | 3 | lecture-nov26 | 873-879 | 2155.0 | 2173.5 | REJECTED | ATP (2026-11-26): Rejected as partial; only compares maps vs. semi-structured objects without naming structured types as best. |
| Q5 | 1 | lecture-nov26 | 432-455 | 1066.1 | 1126.0 | CONFIRMED | ATP (2026-11-26): Confirmed cues 432-455; covers all three AI_PARSE_DOCUMENT modes (OCR, layout, and Agentic). |
| Q6 | 1 | lecture-nov26 | 497-504 | 1226.9 | 1248.2 | CONFIRMED | ATP (2026-11-26): cues 505-510; speaker pivots to complaining about manual PDF review, so 497-504 is the exact boundary for core workflow |
| Q6 | 2 | lecture-nov26 | 592-600 | 1450.0 | 1474.7 | CONFIRMED | ATP (2026-11-26): Extended start to 592 to capture full SEC ground-truth clause alongside synthetic data generation (592-600) |
| Q6 | 3 | lab-nov26 | 148-153 | 384.7 | 402.0 | REJECTED | ATP (2026-11-26): Rejected; lab table walkthrough (146-158) rather than conceptual explanation of how to build ground truth. |
| Q7 | 1 | lab-nov26 | 11-26 | 27.0 | 74.5 | CONFIRMED | ATP (2026-11-26): Confirmed cues 11-26; captures the complete step-by-step GitHub workspace connection walkthrough. |
| Q8 | 1 | lab-nov26 | 630-633 | 1656.5 | 1667.2 | CONFIRMED | ATP (2026-11-26): Confirmed cues 630-633; explicitly names the three initial extracted metrics (assets, revenue, EPS diluted). |

## 4. Retrieval run log and frozen rankings
| method | status | searches |
| --- | --- | --- |
| CHARACTER | OK | 8 |
| CUE | OK | 8 |

| frozen_at | run_id | ranked_rows | run_log_rows | ranked_md5 | note |
| --- | --- | --- | --- | --- | --- |
| 2026-11-26 13:59:09.894000-08:00 | 8a3eacd62917 | 48 | 16 | 7a4d6c5581f3994c654d9efdf9b79154 | first export: rankings frozen; 2026-11-26: header line lowercased to the README column names (data rows unchanged, rankings not rerun) |

## 5. Part E answer runs (final and earlier attempts)
| attempt | question_id | retrieval_method | quote_check | cited_jump | abstained | answer |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Q5 | CUE | NO_QUOTE |  | True | I could not find that in the assigned transcripts. |
| 1 | U1 | CUE | NO_QUOTE |  | True | I could not find that in the assigned transcripts. |
| 2 | Q5 | CHARACTER | MISMATCH | 17:16 | False | The three AI_PARSE_DOCUMENT modes described in the lecture are OCR (optical character recognition), Layout, and Agentic. |
| 2 | U1 | CHARACTER | NO_QUOTE |  | True | I could not find that in the assigned transcripts. |
| final | Q5 | CHARACTER | EXACT | 17:16 | False | The three AI_PARSE_DOCUMENT modes described are OCR (optical character recognition that just reads characters), layout ( |
| final | U1 | CHARACTER | NO_QUOTE |  | True | I could not find that in the assigned transcripts. |

## 6. Transcript inventory (Part A, redacted)
| lesson_slot | lesson_slug | run_id | fetched_at | cue_count | status |
| --- | --- | --- | --- | --- | --- |
| 1 | unstructureddatamodelingonsnowflakeday1lecture-nov26 | 9be32ed68b2a4c149841565f2c3f9f16 | 2026-11-25 11:01:34.340000-08:00 | 1057 | READY |
| 2 | unstructureddatamodelingonsnowflakeday1lab-nov26 | 9be32ed68b2a4c149841565f2c3f9f16 | 2026-11-25 11:01:50.511000-08:00 | 1224 | READY |

## 7. Run history (homework runbook)
| started_at | run_id | status | note |
| --- | --- | --- | --- |
| 2026-11-26 08:59:07.720000-08:00 | 66551e3cef72 | SUCCESS | HW1 build: Parts A, B and the D.0 ground-truth search |
| 2026-11-26 09:05:12.461000-08:00 | 9ff3e9004fd0 | SUCCESS | HW1 D.0: ground-truth proposals (steps 3-5) added for review |
| 2026-11-26 13:54:43.377000-08:00 | 0611df3cc824 | SUCCESS | HW1 scored run: ground truth reviewed (10 confirmed, 2 rejected); Parts C, D, E and submission |
| 2026-11-26 13:58:10.181000-08:00 | 8a3eacd62917 | FAILED | HW1 scored run: ground truth reviewed (10 confirmed, 2 rejected); Parts C, D, E and submission |
| 2026-11-26 14:10:03.500000-08:00 | e8110363835e | FAILED | HW1 scored run: ground truth reviewed (10 confirmed, 2 rejected); Parts C, D, E and submission |
| 2026-11-26 14:13:19.427000-08:00 | 5dc68593fb42 | SUCCESS | HW1 scored run: ground truth reviewed (10 confirmed, 2 rejected); Parts C, D, E and submission |
| 2026-11-26 15:48:28.321000-08:00 | b98eb533364c | SUCCESS | HW1 scored run: ground truth reviewed (10 confirmed, 2 rejected); Parts C, D, E and submission |
| 2026-11-26 16:11:54.806000-08:00 | edff9f0975bc | DRY_RUN | Dry run: plan check after the lab re-fetched transcripts (2026-11-26 lab run cf9b6d2c9726) |
| 2026-11-26 19:55:00.191000-08:00 | 85de6f7143e3 | DRY_RUN | Dry run: plan check after the lab re-fetched transcripts (2026-11-26 lab run cf9b6d2c9726) |
| 2026-11-26 19:56:20.939000-08:00 | ef9817bae2de | DRY_RUN | Dry run: verify every step SKIPs after the content-only transcript fingerprint and baseline acceptance |
| 2026-11-26 19:57:28.684000-08:00 | f8c6b5cce38f | SUCCESS | HW1 final: analyst notes rewritten by ATP; results.md refreshed; every step SKIPs (content-only transcript fin |
| 2026-11-30 09:09:55.558000-08:00 | 9df672dc2dc7 | SUCCESS | HW1 final: analyst notes rewritten by ATP; results.md refreshed; every step SKIPs (content-only transcript fin |
| 2026-11-30 09:42:15.158000-08:00 | a93d24a09b0e | DRY_RUN | Portability: fmt_ts in the homework schema, schema-relative SQL; baseline accepted (no data or result changes) |
| 2026-11-30 09:43:39.070000-08:00 | 012b17c4cccd | DRY_RUN | Portability: fmt_ts in the homework schema, schema-relative SQL; baseline accepted (no data or result changes) |

## 8. Files in this export
| file | rows |
| --- | --- |
| tables/AI_TOKEN_RATES.csv | 0.0 |
| tables/HITL_REVIEWS.csv | 0.0 |
| tables/HW1_ANSWER_CONTEXT.csv | 6.0 |
| tables/HW1_ANSWER_CONTEXT_ATTEMPT1.csv | 6.0 |
| tables/HW1_ANSWER_RUNS.csv | 2.0 |
| tables/HW1_ANSWER_RUNS_ATTEMPT1.csv | 2.0 |
| tables/HW1_ANSWER_RUNS_ATTEMPT2.csv | 2.0 |
| tables/HW1_B_DIAGNOSTICS.csv | 2.0 |
| tables/HW1_B_LENGTHS.csv | 4.0 |
| tables/HW1_CHUNKS_CHARACTER.csv | 75.0 |
| tables/HW1_CHUNKS_CUE.csv | 148.0 |
| tables/HW1_CHUNK_EMBEDDINGS.csv | 223.0 |
| tables/HW1_CUES.csv | 2281.0 |
| tables/HW1_D_BEST_HIT.csv | 13.0 |
| tables/HW1_D_QUALIFYING.csv | 18.0 |
| tables/HW1_D_QUESTION_DETAIL.csv | 16.0 |
| tables/HW1_D_SCORES.csv | 2.0 |
| tables/HW1_GROUND_TRUTH.csv | 12.0 |
| tables/HW1_GT_EVIDENCE_HITS.csv | 210.0 |
| tables/HW1_GT_LABELS.csv | 12.0 |
| tables/HW1_GT_SEARCH_TERMS.csv | 20.0 |
| tables/HW1_INGEST_EVIDENCE.csv | 9.0 |
| tables/HW1_QUESTION_EMBEDDINGS.csv | 9.0 |
| tables/HW1_RANKED_RESULTS.csv | 48.0 |
| tables/HW1_RANKING_FREEZE.csv | 1.0 |
| tables/HW1_RUN_LOG.csv | 16.0 |
| tables/HW1_TRANSCRIPT_INVENTORY.csv | 2.0 |
| tables/RETRIEVAL_QUESTION_SCORES_HISTORY.csv | 0.0 |
| tables/RUNBOOK_AI_USAGE.csv | 0.0 |
| tables/RUNBOOK_RUNS.csv | 14.0 |
| tables/RUNBOOK_SOURCE_FRESHNESS.csv | 0.0 |
| tables/RUNBOOK_STEP_RUNS.csv | 104.0 |
| tables/SLIDE_DESCRIPTIONS_HISTORY.csv | 0.0 |
| views/HW1_ASSIGNED_LESSONS.csv | 2.0 |
| views/HW1_CHUNKS.csv | 223.0 |
| views/HW1_QUESTIONS.csv | 9.0 |
| views/RETRIEVAL_SCORES_HISTORY.csv | 0.0 |
| tables/LESSON_TRANSCRIPTS.csv (lab schema, 2 assigned lessons) | 2.0 |
| ddl/tables.sql |  |
| ddl/views.sql |  |
| ddl/functions.sql |  |
| ddl/lab_tables.sql |  |
| ddl/column_types.json |  |
| verify.csv |  |
| prerequisites.md |  |

## How to restore
1. Put the unzipped project in a Snowflake workspace (or a git-backed workspace from your GitHub repo).
2. Check `prerequisites.md`.
3. Open `homework_metadata/hw1_restore.ipynb`, set role, database, warehouse, schema and `EXPORT_DATE = "2026-11-30"`, and run it top to bottom.
4. Run `homework_metadata/homework_pipeline_runbook.ipynb`: every step should SKIP.

The analyst write-up is `homework_metadata/hw1_analyst_notes.md`; the submitted results are in `results/hw1/submission/`.
