# HW1 "Find the Moment" (Snowflake unstructured data, week 1 homework)

A Snowflake search workflow that answers a question about a lesson and tells the learner where to jump in the recording.
It compares CHARACTER chunks (estimated times) with CUE windows (the API's timed cues), measures retrieval (Hit@3) and timestamp accuracy (jump error),
and generates cited answers with quote verification.

| Path | What |
| --- | --- |
| `homework_metadata/homework_README.md` | the assignment and its requirements |
| `homework_metadata/homework_pipeline_runbook.ipynb` | the runbook: every requirement in its own cell |
| `homework_metadata/sql/` | the SQL sections the runbook runs (A, B, D.0 ground truth, C, D, E) |
| `homework_metadata/hw1_analyst_notes.md` | the analyst write-up (diagnosis, takeaways, next steps) |
| `results/hw1/submission/` | the submitted deliverables (`ranked_results.csv`, `run_log.csv`, `results.md`, ...) |
| `results/hw1/export_2026-11-30/` | every table as CSV, DDL, column types, `SUMMARY.md` (results), `verify.csv` |
| `homework_metadata/hw1_restore.ipynb` | rebuilds the schema from the export in any account |
| `lab_metadata/`, `sql/` | the shared runbook engine and config the homework uses |

Restore: see `results/hw1/export_2026-11-30/SUMMARY.md` (How to restore) and `prerequisites.md`.
