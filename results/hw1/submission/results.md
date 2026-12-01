# HW1 Find the Moment: results

Schema `BOOTCAMP.ATP524_HW1`; runbook `homework_metadata/homework_pipeline_runbook.ipynb` (latest run `f8c6b5cce38f`). The reference views live in `ATP524_HW1` with the homework objects, not in the Day 2 schema; they are created unchanged from `reference.sql`.

## A. Transcript inventory (redacted)
| LESSON_SLOT | LESSON_SLUG | RUN_ID | FETCHED_AT | CUE_COUNT | TRANSCRIPT_CHARS | DURATION_SECONDS | STATUS |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | unstructureddatamodelingonsnowflakeday1lecture-nov26 | 9be32ed68b2a4c149841565f2c3f9f16 | 2026-11-25 11:01:34.340000-08:00 | 1057 | 45181 | 2574.0 | READY |
| 2 | unstructureddatamodelingonsnowflakeday1lab-nov26 | 9be32ed68b2a4c149841565f2c3f9f16 | 2026-11-25 11:01:50.511000-08:00 | 1224 | 51637 | 3319.5 | READY |

Both readiness checks returned TRUE. No ingestion was needed (`hw1_ingest_evidence`).

## B. Two chunk corpora
- **CHARACTER:** the lab's 04b on the two lessons; 1,500 characters / 200 overlap; times estimated from character position and duration.
- **CUE:** included cues grouped by `FLOOR(cue_start / 40)`; window = first cue's start to last cue's end, so a cue is never cut.
- **Checks:** assumptions (one transcript row per lesson, chronological cue order) hold. Exclusions: README filter 0, hygiene 0. Every included cue is in exactly one window; no processing gaps; pauses over 5 s are recording pauses (listed in the notebook).

| METHOD | LESSON_SLUG | WINDOWS | MIN_SECONDS | P25_SECONDS | MEDIAN_SECONDS | P75_SECONDS | MAX_SECONDS | MIN_CHARS | MEDIAN_CHARS | MAX_CHARS | AVG_CUES_PER_WINDOW |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| CHARACTER | unstructureddatamodelingonsnowflakeday1lab-nov26 | 40 | 59.9 | 96.1 | 96.2 | 96.3 | 96.4 | 932 | 1497 | 1499 |  |
| CHARACTER | unstructureddatamodelingonsnowflakeday1lecture-nov26 | 35 | 55.0 | 85.2 | 85.3 | 85.4 | 85.4 | 964 | 1497 | 1499 |  |
| CUE | unstructureddatamodelingonsnowflakeday1lab-nov26 | 83 | 33.8 | 37.9 | 39.4 | 40.7 | 46.0 | 280 | 599 | 811 | 14.7 |
| CUE | unstructureddatamodelingonsnowflakeday1lecture-nov26 | 65 | 8.9 | 38.5 | 39.7 | 41.4 | 44.6 | 184 | 673 | 842 | 16.3 |

| LESSON_SLUG | TRANSCRIPT_ROWS_PER_LESSON | RAW_CUES | README_FILTER_EXCLUDED | HYGIENE_EXCLUDED | INCLUDED_CUES | OUT_OF_ORDER_CUES | OVERLAPPING_CUE_PAIRS | PAUSES_OVER_5S | MEDIAN_GAP_SECONDS | P95_GAP_SECONDS | MAX_GAP_SECONDS | CUE_WINDOWS | CHARACTER_CHUNKS | CHARACTER_EXCLUDED | ASSUMPTION_ONE_ROW_OK | ASSUMPTION_ORDER_OK |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| unstructureddatamodelingonsnowflakeday1lab-nov26 | 1 | 1224 | 0 | 0 | 1224 | 0 | 0 | 7 | 0.0 | 1.63 | 7.84 | 83 | 40 | 0 | True | True |
| unstructureddatamodelingonsnowflakeday1lecture-nov26 | 1 | 1057 | 0 | 0 | 1057 | 0 | 0 | 0 | 0.0 | 0.81 | 3.23 | 65 | 35 | 0 | True | True |

## D.0 Ground truth (blind, reviewer-confirmed)
Intervals were proposed from the transcript before any ranking, reviewed by the analyst (status and note per row), and stored as cue ranges, with seconds derived from the cues.

| QUESTION_ID | INTERVAL_ID | LESSON | CUES | START_S | END_S | STATUS | REVIEWER_NOTE |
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

## C. Controlled retrieval
| control | value | where |
| --- | --- | --- |
| Input | view hw1_chunks: the two assigned lessons only | same view, filtered by method |
| Text formatting | TRIM(REGEXP_REPLACE(text, '\s+', ' ')) | applied in B2 and B3 |
| Embedding model | snowflake-arctic-embed-l-v2.0 | $text_embed_model (the lab's) |
| Embedding rule | documents as-is; queries 'query: ' + question text | same as the lab's 06b / 09c |
| Query input | question text only (hw1_questions.question_text) | no evidence, no lesson hint |
| Ranking | VECTOR_COSINE_SIMILARITY, each corpus ranked separately | C2.build |
| Top-k | 3 | $hw1_top_k |
| Tie-break | source_id ascending | ORDER BY score DESC, source_id |
| Jump rule | jump_second = chunk start_second | same rule for both methods |
| Questions | Q1-Q8 (is_scored); U1 excluded from ranking and run log | U1 is used only in Part E |
| Evidence intervals | not read by C1 or C2 | labelled blind in D.0, before ranking |

Exports: `ranked_results.csv` (48 rows), `run_log.csv` (16 rows).

## D. Scores (original Part D, against the confirmed intervals)
| METHOD | QUESTIONS_HIT | SCORED_QUESTIONS | HIT_AT_3 | SEARCHES_OK | SEARCHES_ZERO_ROWS | SEARCHES_FAILED | SEARCHES_MISSING | PAIRED_N | PAIRED_MEDIAN_JUMP_ERROR_SECONDS |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| CHARACTER | 7 | 8 | 0.875 | 8 | 0 | 0 | 0 | 6 | 26.5 |
| CUE | 6 | 8 | 0.750 | 8 | 0 | 0 | 0 | 6 | 20.7 |

| QUESTION_ID | METHOD | HIT_AT_3 | BEST_RANK | BEST_SOURCE_ID | JUMP_SECOND | INTERVAL_START | INTERVAL_END | JUMP_ERROR_SECONDS | JUMP_MINUS_INTERVAL_START | BEST_CHUNK_SECONDS |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Q1 | CHARACTER | HIT | 2.0 | unstructureddatamodelingonsnowflakeday1lecture-nov26:char:0010 | 740.7 | 740.8 | 758.8 | 0.1 | -0.1 | 85.1 |
| Q1 | CUE | HIT | 2.0 | unstructureddatamodelingonsnowflakeday1lecture-nov26:cue:0018 | 720.3 | 740.8 | 758.8 | 20.5 | -20.5 | 42.9 |
| Q2 | CHARACTER | HIT | 1.0 | unstructureddatamodelingonsnowflakeday1lecture-nov26:char:0007 | 518.7 | 544.6 | 562.9 | 25.9 | -25.9 | 85.3 |
| Q2 | CUE | HIT | 1.0 | unstructureddatamodelingonsnowflakeday1lecture-nov26:cue:0013 | 523.7 | 544.6 | 562.9 | 20.9 | -20.9 | 39.1 |
| Q3 | CHARACTER | HIT | 1.0 | unstructureddatamodelingonsnowflakeday1lecture-nov26:char:0023 | 1704.2 | 1704.2 | 1738.4 | 0.0 | 0.0 | 85.2 |
| Q3 | CUE | HIT | 3.0 | unstructureddatamodelingonsnowflakeday1lecture-nov26:cue:0042 | 1681.7 | 1704.2 | 1738.4 | 22.5 | -22.5 | 44.2 |
| Q4 | CHARACTER | HIT | 3.0 | unstructureddatamodelingonsnowflakeday1lecture-nov26:char:0029 | 2148.6 | 2187.6 | 2196.7 | 39.0 | -39.0 | 85.4 |
| Q4 | CUE | HIT | 3.0 | unstructureddatamodelingonsnowflakeday1lecture-nov26:cue:0047 | 1884.5 | 1884.5 | 1892.8 | 0.0 | 0.0 | 35.8 |
| Q5 | CHARACTER | HIT | 1.0 | unstructureddatamodelingonsnowflakeday1lecture-nov26:char:0014 | 1036.2 | 1066.1 | 1126.0 | 29.9 | -29.9 | 85.4 |
| Q5 | CUE | HIT | 1.0 | unstructureddatamodelingonsnowflakeday1lecture-nov26:cue:0026 | 1040.2 | 1066.1 | 1126.0 | 25.9 | -25.9 | 41.1 |
| Q6 | CHARACTER | HIT | 2.0 | unstructureddatamodelingonsnowflakeday1lecture-nov26:char:0019 | 1406.6 | 1450.0 | 1474.7 | 43.4 | -43.4 | 85.4 |
| Q6 | CUE | MISS |  |  |  |  |  |  |  |  |
| Q7 | CHARACTER | HIT | 1.0 | unstructureddatamodelingonsnowflakeday1lab-nov26:char:0000 | 0.0 | 27.0 | 74.5 | 27.0 | -27.0 | 96.1 |
| Q7 | CUE | HIT | 1.0 | unstructureddatamodelingonsnowflakeday1lab-nov26:cue:0001 | 45.9 | 27.0 | 74.5 | 0.0 | 18.9 | 35.9 |
| Q8 | CHARACTER | MISS |  |  |  |  |  |  |  |  |
| Q8 | CUE | MISS |  |  |  |  |  |  |  |  |

## Analyst notes

> Informed from frozen results (2026-11-26) in `b_lengths.csv`,
> `d_question_detail.csv`, `d_review_top3.csv` or `run_log.csv`.
>
> Summary: while the shortcut `CHARACTER` method, using mathematically derived guess of the timestamp, finds the right passage (Hit@3: 87.5% vs. 75.0%), the `CUE` method, using the API to ingest the transcript:cues, sends the learner to the more accurate video timestamp (Jump Error: 20.7 s vs. 26.5 s)
> `CHARACTER` approach shortcut math: ` ((start_char - 1) / total_characters * duration_seconds)`
> `CUE` approach better standard: `LATERAL FLATTEN(INPUT => t.transcript:cues)`

### 1. Pre-Retrieval Chunk Sizing & Trade-Offs (B.req5)

* **CUE windows align closely with the 40 s target:** Median duration is **39.4 s** (lab) and **39.7 s** (lecture), with an interquartile range of **38–41 s** and a max of **46.0 s** (where a final cue runs past the bucket edge). The short outlier is the lecture's closing window (**8.9 s**, `cue:0064`), while the lab's shortest window is **33.8 s** (`cue:0062`). Median text length is **599–673 characters**.
* **CHARACTER chunks are more than twice as wide in time:** Median duration is **96.2 s** (lab) and **85.3 s** (lecture), nearly constant because timestamps are linearly interpolated from a fixed **1,500-character** window (`(start_char - 1) / total_characters * duration_seconds`), with only each lesson's final chunk shorter (**59.9 s** and **55.0 s**).
* **Expected architectural trade-off:**
  * **Coarse Retrieval Recall (`Hit@3`):** A 1,500-character chunk acts as a larger context window (~220–275 words plus 200-character overlap), capturing repeated terminology and keeping multi-sentence explanations intact—making it easier to overlap a ground-truth interval inside the top 3.
  * **Timestamp Precision (`Jump Error`):** Because `CHARACTER` assumes constant speaking speed across the entire video, pauses or live-coding demos cause linear timestamp interpolation to **drift** away from actual spoken audio, and `start_second` can land up to ~90 s before the target sentence. `CUE` windows anchor directly to API cue timestamps (`0 s` clock drift), but tighter 40 s boundaries risk splitting a longer explanation across two adjacent windows.

- **What this means for retrieval:**
  - a CHARACTER chunk covers more speech, so it overlaps an evidence interval more easily;
  - its start (the jump point) can sit up to about 90 s before the answer;
  - its text mixes several topics, which dilutes the embedding.
  
---

### 2. Retrieval & Timestamp Accuracy Diagnosis (D.diagnosis)

#### Executive Summary of Scores
* **Execution hygiene:** All **16 scored searches** completed cleanly (`run_log.csv`: 16 `OK`, 0 zero-row, 0 failed).
* **Top-of-funnel retrieval (`Hit@3`):** `CHARACTER` achieved **0.875 (7/8)** vs. `CUE` at **0.750 (6/8)**—confirming that wider overlapping windows surface relevant passages for 7 out of 8 learner questions before answer generation begins.
* **User jump precision (`Paired Median Jump Error`, `N = 6` shared hits):** `CUE` outperformed `CHARACTER` (**20.7 s** vs. **26.5 s**). Filtering to the 6 questions both methods hit ensures an apples-to-apples comparison without penalizing the better retriever method for harder queries, while using the **median** prevents single outliers from skewing the metric.

#### Case Study 1: Retrieval Miss via Hard Semantic Distractor (`Q8`)
* **Observation:** Both methods missed **Q8** (*"Which three financial metrics does the Day 1 lab extract first?"*; ground truth: lab cues `630–633`, `1656.5–1667.2 s`).
  * **CUE (`cue:0041`, `1642.5–1679.1 s`):** Ranked **4th** (`0.3092`), missing the top-3 cutoff by just **0.0245** behind Rank 3 (`0.3337`). Ranks 1 and 2 (`cue:0010` at `0.4045` and `cue:0011` at `0.3658`) retrieved an earlier walkthrough of a **10-metric catalog** (`402.0–482.6 s`).
  * **CHARACTER (`char:0019`, `1588.3–1684.5 s`):** Buried at **Rank 14** (`0.2628`). The brief 10.7 s answer was diluted inside a 96.2 s chunk dominated by ingestion error troubleshooting, while adjacent `char:0020` (Rank 3, `1671.9 s`) started **4.7 s after** the evidence ended—a near miss with zero temporal overlap.
* **Analytical takeaway:** This is a **ranking failure caused by a semantic distractor**, not a timestamp issue. Dense embeddings (`AI_EMBED`) match overall topic density ("financial metrics", "extract") and do not strongly encode sequence constraints like `"first"` or `"3 values"`.

#### Case Study 2: Timestamp Drift & Lead-In Offset (`Q4` vs. `Q1`)
* **Poorly placed jump (`Q4`, `CHARACTER`):** Rank 3 (`...lecture-nov26:char:0029`, `2148.6–2234.0 s`) captures the full ground-truth interval (`2187.6–2196.7 s`), earning a `Hit@3`, but jumps **39.0 s early**. A learner clicking that citation must listen through 39 seconds of prior discussion (maps vs. objects and `VARIANT` types) before reaching the compression hierarchy. By contrast, `CUE`'s Rank 3 (`cue:0047`) lands at `1884.5 s` (**0.0 s error**) on the earlier compression trade-off interval.
* **Boundary luck vs. structural drift (`Q1`):** On Q1 (`740.8–758.8 s`), `CHARACTER` (`char:0010`) happened to start at `740.7 s` (**0.1 s error**) due to where the 1,500-character cut fell, whereas `CUE` (`cue:0018`, `720.3–763.3 s`) landed **20.5 s early** because the answer began halfway through its 40 s bucket. While individual boundaries can favor either method by chance, `CHARACTER` carries structural clock-drift bias across varying speaking paces.


___

### 3. Generation, Abstention & Citation Verification (Part E)
* **Boundary-split abstention (`Attempt 1`, `CUE` on `Q5`):** Q5's explanation of the three `AI_PARSE_DOCUMENT` modes spans **59.9 s** (`1066.1–1126.0 s`) across two buckets (`cue:0026` for OCR; `cue:0027` for layout and agentic). Because `cue:0027` fell outside the top 3, `AI_COMPLETE` faithfully abstained rather than inventing the missing modes—demonstrating safe abstention at the cost of recall.
    * RAG concept: context fragmentation (boundary split): even if retrieval hits the right topic (Hit@3 = 1), if the chunk size (seconds) is smaller than the answer span (seconds), the retrieval generator lacks enough evidence to answer safely.
* **Prompt tightening for verbatim verification (`Attempt 2` -> `Attempt 3`, `CHARACTER` on `Q5`):** Switching to `CHARACTER` for an `85.4` second chunk (`char:0014`, `1036.2–1121.6 s`) that supplied all three modes in one chunk. In Attempt 2, the model answered accurately (`OCR`, `Layout`, `Agentic`) but stitched three non-adjacent sentences into one quote (`MISMATCH`).
    * RAG concept: citation hallucination / non-contiguous paraphrasing: unless constrained, LLMs summarize or splice sentences together, which fails this programmatic text quote verification.
* **Updating the `AI_COMPLETE` prompt in Attempt 3** to require a single contiguous verbatim passage produced an **`EXACT`** programmatic substring match with a verified jump point (`17:16`).
* **Unsupported query guardrail (`U1`):** Across all three attempts and both corpora, `AI_COMPLETE` strictly returned the required abstention string (`"I could not find that in the assigned transcripts."`).
    * RAG Concept: prompt engineering + deterministic guardrails: the ranked results created in `hw1_c_retrieval.sql` (`hw1_ranked_results` table) remained frozen. Instead, downstream prompt was fixed and all 3 attempts transparently documented in tables for audit trail and transparency.


---

### 4. Core Analytical Takeaways & Implications

* **Why comparing both methods matters (The "Good Retrieval, Bad Jump" Trap):**
  * Treating a video transcript like a standard text document—running `SPLIT_TEXT_RECURSIVE_CHARACTER` on `transcript_text` and linearly interpolating timestamps from character ratios (`(start_char - 1) / total_characters * duration_seconds`)—is a common engineering shortcut because it works identically across PDFs and transcripts.
  * Looking at **Hit@3 alone (`0.875` vs. `0.750`)** would make `CHARACTER` look like the clear winner. Measuring **Paired Median Jump Error (`26.5 s` vs. `20.7 s`)** exposes the hidden cost of that shortcut: linear interpolation assumes constant speaking speed from start to finish, so silent coding demos and pacing changes cause timestamps to drift (landing **39.0 s early** on Q4). When timed captions (`transcript:cues`) exist in the API payload, character-ratio estimation should only ever serve as a baseline control—never the production timestamp source.

* **The Fundamental Chunk-Size Trade-Off:**
  * **Wider windows boost recall (`Hit@3`), narrower windows boost jump precision:** `CHARACTER` chunks had a median of **85.3–96.2 s** (with 200-character overlap), easily capturing multi-sentence explanations like Q5 (**59.9 s** answer span) in a single embedding vector.
  * Fixed **40 s `CUE` buckets** (`39.4–39.7 s` median) stayed anchored to spoken timestamps, but split Q5 across two windows (`cue:0026` and `cue:0027`), triggering an abstention in Part E Attempt 1.

* **Embeddings Match Topic Density Over Sequence Constraints:**
  * On **Q8** (*"Which three financial metrics does the Day 1 lab extract first?"*), dense embeddings (`AI_EMBED`) ranked an earlier **10-metric catalog walkthrough** ahead of the actual 3-metric extraction (`cue:0041` missed top-3 at **Rank 4**, `0.0245` below Rank 3; `char:0019` was diluted to **Rank 14**). Vector similarity captures overall topical overlap ("financial metrics", "extract") rather than ordinal constraints (`"first"`, `"3 values"`).

---
### 5. Recommended Next Steps for Production
Based on these findings, neither pure character chunking nor fixed 40 s cue bucketing is optimal on its own. Recommended architecture improvements:
1. **Decouple retrieval window size from jump-point timestamps:** Build **overlapping cue-aligned windows of ~60–90 seconds (matching the 59.9 s Q5 answer span and CHARACTER's 85.3–96.2 s median window length)** Group consecutive cues into **~60–90 second overlapping windows** while deriving `start_second` and `end_second` strictly from the boundary cues (`MIN_BY(cue_start)` / `MAX_BY(cue_end)`). This eliminates character-ratio drift while preventing multi-sentence answers from splitting across buckets.
   * This 60-90 second range came from the actual data in b_lengths.csv and the ground-truth interval durations in d0_ground_truth.csv
   * Preserve `CHARACTER`'s higher `87.5%` recall (7/8 questions) and prevent 60 s explanations like Q5 from splitting, while storing the **first cue's (`hw1_cues` table) `cue_start`** (or moving to the highest-scoring sub-cue inside the winning window) as `jump_second` to eliminate character-ratio drift.
        * "Window" (`hw1_chunks_cue`) is a group of ~15 consecutive cues bundled together into a searchable chunk. Thus one window = parent chunk; the 15 individual cues inside this window are cues, sometimes also referred to as 'sub-cue'. Data source for the 15: `b_lengths.csv`, `avg_cues_per_window` is 14.7 (lab) and 16.3 (lecture).
        - character-ratio calculation assumes speaker talks at a constant speed (total characters/ total video seconds = # characters per second) from start to end. But in the real-world, speech fluctuates. `CHARACTER` linearly interpolates timestamps from character ratios; thus, whenever the speaker pauses, runs a silent coding demo, or changes speaking pace, that linear clock drifts—producing errors like **Q4** (char:0029) which lands **39.0 seconds early**.
        - Understanding drift helps explain why `CUE` chunking method performed better for timestamp precisions (`20.7 s` vs. `26.5 s`).
        - This assignment helped show the steps to take if source data only has plain text + total duration (no .srt or .vtt cue timestamps) -- linearly interpolating timestamps using character ratios is a reasonable fallback option, which is what the `CHARACTER` method does (`SPLIT_TEXT_RECURSIVE_CHARACTER(full_text, 1500, 200)`).
        - The gold standard is the `CUE` method that we learned in this homework which flattens the actual time captions (`transcript:cues`), groups consecutive spoken lines into a chosen ~40 second windows without cutting sentences in half, and uses the real, recorded timestamps of the first and last cue (`MIN_BY(cue_start)` / `MAX_BY(cue_end)`).
          
2. **Set `jump_second` to the Best Sub-Cue Inside the Winning Window:**
   * After retrieving the top-ranked 60–90 s window (determined from the data itself), score the individual 3–5 s cues inside that window against the question and set `jump_second` to the `cue_start` of the highest-scoring cue. This can help eliminate lead-in wait time (such as Q4's 39 s preamble) where a user is taken to a point before the answer and needs to wait.
     
3. **Add hybrid lexical search or a cross-encoder reranker:** Combine `VECTOR_COSINE_SIMILARITY` with keyword/BM25 scoring (e.g., Snowflake `CORTEX_SEARCH` hybrid mode) or a reranker over the top 10 candidates to resolve sequence/count constraints (`"first"`, `"3 values"`) and push borderline hits like Q8 (`cue:0041` at Rank 4) into the top 3.

   
4. **Keep programmatic quote verification in the serving layer:** Retain the deterministic substring check before surfacing jump links so paraphrased or stitched quotes are flagged before reaching learners.

## E. Cited answers (final run)
| QUESTION_ID | RETRIEVAL_METHOD | ANSWER | QUOTE | QUOTE_CHECK | CITED_SOURCE_ID | CITED_LESSON_SLUG | CITED_JUMP | ABSTAINED |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| Q5 | CHARACTER | The three AI_PARSE_DOCUMENT modes described are OCR (optical character recognition that just reads characters), layout (which looks at pages, tables, and values using more AI), and agentic (the newest mode that can parse graphs and provide coordinate values). | OCR is just like where it reads the characters, it just reads the characters from the document and it's very fast. It doesn't try to make sense of anything. If there's an image, it just doesn't use, it's, it's OCR, you know, OCR stands for optical character recognition | EXACT | unstructureddatamodelingonsnowflakeday1lecture-nov26:char:0014 | unstructureddatamodelingonsnowflakeday1lecture-nov26 | 17:16 | False |
| U1 | CHARACTER | I could not find that in the assigned transcripts. |  | NO_QUOTE |  |  |  | True |

Lesson and timestamp come from the retrieved row of the cited source, not the model. No jump link: the API documents no player URL with a time parameter.

### Earlier answer attempts, kept as evidence
- **Attempt 1 (CUE sources):** Q5 abstained; its answer is split across `cue:0026` and `cue:0027`, and `cue:0027` was not retrieved.
- **Attempt 2 (CHARACTER sources):** Q5 answered correctly, but its quote joined three non-adjacent sentences, so the quote check recorded `MISMATCH` instead of passing it.
- **Attempt 3:** the final run above; the prompt now requires one contiguous passage.
- U1 abstained in every attempt.

| ATTEMPT | QUESTION_ID | RETRIEVAL_METHOD | ANSWER | QUOTE | QUOTE_CHECK | ABSTAINED |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Q5 | CUE | I could not find that in the assigned transcripts. |  | NO_QUOTE | True |
| 1 | U1 | CUE | I could not find that in the assigned transcripts. |  | NO_QUOTE | True |
| 2 | Q5 | CHARACTER | The three AI_PARSE_DOCUMENT modes described in the lecture are OCR (optical character recognition), Layout, and Agentic. | OCR is just like where it reads the characters, it just reads the characters from the document and it's very fast. A layout is where now we're gonna be looking at different pages, we're gonna be looking at different values and pages and tables. Agentic is like the new thing. | MISMATCH | False |
| 2 | U1 | CHARACTER | I could not find that in the assigned transcripts. |  | NO_QUOTE | True |

### Retrieved context used to check them
| QUESTION_ID | RANK | SOURCE_ID | LESSON_SLUG | JUMP | CHUNK_TEXT |
| --- | --- | --- | --- | --- | --- |
| Q5 | 1 | unstructureddatamodelingonsnowflakeday1lecture-nov26:char:0014 | unstructureddatamodelingonsnowflakeday1lecture-nov26 | 17:16 | about, but there's 3 ways that you can kind of use AI parse document. So in today's lab, we're gonna be going over AI parse document and AI extract. We're gonna be looking at all of this. They're pretty cool things. So with AI parse. Document, there's basically 3 options. OCR is just like where it reads the characters, it just reads the characters from the document and it's very fast. It doesn't try to make sense of anything. If there's an image, it just doesn't use, it's, it's OCR, you know, OCR stands for optical character recognition, so it's just looking for the letters and numbers in the, in the document and then giving you back the letters and numbers. That's literally all it's doing. A layout is where now we're gonna be looking at different pages, we're gonna be looking at different values and pages and tables and it's gonna try to actually use more AI and more knowledge there. So that's gonna be another powerful way. To go about doing stuff with layout. Agentic is like the new thing. Agentic literally just got added like a month ago, so we can try out Agentic as well to like make sense of even more stuff like it will try to, it, it will literally like try to parse the graphs for you and like tell you like the X and Y values of the coordinates and it's pretty cool. It's pretty cool stuff. AI parse document is a very powerful function. We're also gonna be working with AI extract today. AI extract. It's like, cause if you're looking for something very specific, you need |
| Q5 | 2 | unstructureddatamodelingonsnowflakeday1lecture-nov26:char:0015 | unstructureddatamodelingonsnowflakeday1lecture-nov26 | 18:30 | cool stuff. AI parse document is a very powerful function. We're also gonna be working with AI extract today. AI extract. It's like, cause if you're looking for something very specific, you need to use AI extract. AI parse document is just trying to give you the overall structure of the document whereas AI AI extract is how you actually get actual meaningful metrics out of your documents. And then AI embed is how you can turn those, you know, facts and information into vectors which you can use later for uh rag and, and, and stuff like that. So these are great, right? I mean, lovely, cool, we can parse PDFs, we can parse images. OK, great, right? But what if AI gets it wrong? What if you're doing this on a mission-critical pipeline and it's like, OK, well then like, like you might want to be asking yourself why the hell is your mission-critical pipeline sourcing PDFs? Like can you talk with the upstream provider to not give you a damn PDF and give you a freaking API endpoint? Right, that might be uh the better way to go, but for some reason in 2026, we have lost that reasonable ask. But, but what if they get it wrong? This is when you need evaluations, right? Because this is why, like, if there's anything about AI and that is what it's brought to the data engineering space that I hate. AI is non-deterministic. So you can run AI twice on the same document and get a different result, which is super annoying. And so that non-determinism is something that like I do not like and |
| Q5 | 3 | unstructureddatamodelingonsnowflakeday1lecture-nov26:char:0020 | unstructureddatamodelingonsnowflakeday1lecture-nov26 | 24:40 | their fingers and they're like, let's go and that's what makes them bad engineers because then things break and numbers are wrong and people are like, what the hell is going on? And if you can at least do some of this, then you can actually start using AI in your pipelines and also importantly, you can optimize your prompt because if you have a ground truth, then you can run your synthetic data or your real data, right? Uh, if you have source data extraction, you can use real data or you can run your synthetic PDFs or your real PDFs through your pipeline and then you can see like, OK, which prompt performs better. And then you can actually make it better, right? You and it's not just like oops, like trying new things and try and editing the prompt and crossing your fingers like I hope I'm doing better, right? You can actually battle test it, which is powerful. So, you know, since we don't have a billion dollars to pay humans and experts, we are gonna focus on two versions in today's lab. We're a synthetic generation from structured inputs and then also source data extraction. Those are gonna be the two beautiful amazing ways that we will be generating some ground truth in today's lab. So Remember, uh, this is, uh, the disgusting part of AI parsing. AI parsing always generates a semi-structured output in JSON or or or variant. We'll talk here a little bit more about the variant data type. It's basically the same thing as JSON, like if you want to think about them in the exact |
| U1 | 1 | unstructureddatamodelingonsnowflakeday1lecture-nov26:char:0030 | unstructureddatamodelingonsnowflakeday1lecture-nov26 | 37:02 | all about the compression of the data and that's gonna be the, the way to think about it. Love me some lock-in and avoidance, yup, that's what Iceberg is all about. Our core text function used for both analytics and data engineering? Specific difference? Absolutely. That's gonna be uh the, the way to do things for sure. You can absolutely like, like use both, right? It's both for analytics and data engineering. So specific difference, well, it's like I would say in general like Like analytics and engineering and data engineering in this context are the same, the same profession, like they are the same profession, like they both use this stuff. So there isn't very much of a specific difference, I would say, uh, we're both gonna be using this. Our cortex functions, our cortex functions snowflake functions? Yes. They are snow cortex is snowflake, right? Then you have like and Data bricks has its own AI features and uh it's pretty great. So, uh, let's see here. So regulate the temperature for a more deterministic model. That's one way to do it. Yeah. Manas though, there's actually a trade-off there. I don't know if you've known about this, but that like a lot of times if you turn the temperature of an AI model down to zero, like you actually get worse performance from the model than if the temperature is like 0.1 or whatever and so like there is like It's not as clean cut as just like turn the temperature to zero and you get determinism, which you do, you do get determinism, but |
| U1 | 2 | unstructureddatamodelingonsnowflakeday1lab-nov26:char:0000 | unstructureddatamodelingonsnowflakeday1lab-nov26 | 0:00 | Awesome. Welcome everyone to day one lab. Uh, today we're gonna be looking at, um, unstructured data processing in Snowflake and generating ground truth and setting up our own little servers and processing things. We're gonna be working with a lot of Python today. And a lot of other things. So hopefully, you were able to get into Snowflake. I sent the 3-minute onboarding video and uh we're gonna be starting from this point and then we will, we will go from here. So, the very first thing we want to do to like get working with this is we want to go to workspaces. I go to workspaces. And then within workspaces, we want to hit the little plus here, and then you add a get workspace. So within the Git workspace, we want to add in the um the correct GitHub link here, which is gonna be this one here. We have our Snowflake unstructured data day one lab. So we call this like before. OK, then for our, our API integration, we want to say data expert course git. Then for our credential secret, we want to say course credentials, git, and then we want to say data expert course token. And then we just say, create. And that's it. And now we have a repo. And so this is pretty straightforward. This is how you can get access to the code. You can actually get access to the code even if you don't have a GitHub. That's what's pretty cool about this, like if you, like as long as you can get into Snowflake, then you'll be able to work with the code here cause you can do everything from my GitHub |
| U1 | 3 | unstructureddatamodelingonsnowflakeday1lab-nov26:char:0007 | unstructureddatamodelingonsnowflakeday1lab-nov26 | 9:44 | our first, we're gonna, we're gonna get our ground truth going. So this is going to take a second though, OK? So This is, we're gonna walk through this code. If you are not that familiar with Python, don't get too stressed out. This is gonna be our code in Python and Snow Park. That's what this code is all about. So what this is gonna do here is we're gonna be ingesting the ground truth. One second, we got a bunch of chats here. How do we get the ground truth data? We are getting the, we are getting the ground truth data right now, Sharon. We're gonna be querying the SEC for it. That's what we're gonna be doing. We're gonna be getting the ground truth data literally right now. We're gonna be, we have a pipeline for it. So in here, this and ingest, so in Python, we have ingest SEC ground truth data, right? This is where we're gonna be, we're gonna be ingesting data into our SEC fact table. That's what this is gonna be all about like we're gonna be loading it in. So one of the things I want you guys to do here is, uh, you got to make um like this has, I think this is gonna work. One second. Let me see. Does this have a, cause in session here, I think we have to uh We have to specify our session. Is this, is it not specifying session? It might not be specifying session. Is it have it in here? Cause we need to like specify the, OK, so we have merge SEC facts, right? This is gonna be our way where we're gonna actually load the data in and I think that's gonna be in that other |
