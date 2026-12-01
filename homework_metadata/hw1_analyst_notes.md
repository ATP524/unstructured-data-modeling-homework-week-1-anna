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





