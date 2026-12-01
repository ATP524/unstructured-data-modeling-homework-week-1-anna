# Prerequisites for a restore

| What | Needed |
| --- | --- |
| role | any role with CREATE SCHEMA / TABLE / VIEW / FUNCTION / STAGE in the target database, and the `SNOWFLAKE.CORTEX_USER` database role (source: all_users_role) |
| warehouse | any warehouse (source: compute_wh); set it in `hw1_restore.ipynb` |
| lab schema | the homework SQL reads `atp524.lesson_transcripts` (schema name in the SQL), so the restore creates `<database>.ATP524.LESSON_TRANSCRIPTS` with the two exported rows if it does not exist |
| models | claude-sonnet-4-5, snowflake-arctic-embed-l-v2.0: only needed to rerun C1 (embeddings) or E1 (answers); a restore runs every step as SKIP |
| secrets / API | none: the transcripts are exported, so nothing is fetched from the DataExpert API |
