/* ==========================================================================
   Report B · fixed query
   Report B—"Top Listeners This Month"
   Lists the 20 listeners with the most minutes played in December 2025.
   Hint: idx_plays_played_at already exists. Look closely at the WHERE clause.
         Is the indexed column changed before it is compared?
   ========================================================================== */
-- Original Report B query here (for reference).
SELECT a.account_id, a.name,
       ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM   accounts a
JOIN   plays p ON p.user_id = a.account_id
WHERE  DATE(p.played_at) BETWEEN '2025-12-01' AND '2025-12-31'
GROUP  BY a.account_id, a.name
ORDER  BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT  20;

-- remove index for pre-index EXPLAIN
-- DROP INDEX idx_plays_played_at;

-- Run EXPLAIN (ANALYZE, BUFFERS) on any query against plays
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.account_id, a.name,
       ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM   accounts a
JOIN   plays p ON p.user_id = a.account_id
WHERE  DATE(p.played_at) BETWEEN '2025-12-01' AND '2025-12-31'
GROUP  BY a.account_id, a.name
ORDER  BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT  20;

/* EXPLAIN findings · BEFORE (original query; plain idx_plays_played_at exists)
   Node type on plays : Parallel Seq Scan (2 workers + leader, loops=3)
   Index used         : none (idx_plays_played_at exists but is ignored)
   Estimated rows     : 6,250 per process  (~18,750 total)
   Actual rows        : 40,976.67 per process (122,930 total)
   Note               : DATE(played_at) changes the column before comparing it,
                        so the index can't be used and the planner can't use
                        played_at statistics. It underestimates ~6.5x.
                        959,099 rows removed per process. Buffers ~23,494
                        (hit 16,916 + read 6,578). Execution Time: 101.5 ms
   Full output        : before_plan.txt
*/

-- Add VACUUM ANALYZE to index due to execution time slower without it
DROP INDEX IF EXISTS idx_plays_played_at;
CREATE INDEX idx_plays_played_at ON plays (played_at) INCLUDE (user_id, play_duration_seconds);
VACUUM ANALYZE plays;

-- Fixed Report B query: compare played_at directly with a half-open range
-- (< '2026-01-01' also keeps plays later in the day on Dec 31).
EXPLAIN (ANALYZE, BUFFERS)
SELECT a.account_id, a.name,
       ROUND(SUM(p.play_duration_seconds) / 60.0, 1) AS minutes
FROM   accounts a
JOIN   plays p ON p.user_id = a.account_id
WHERE  p.played_at >= '2025-12-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY a.account_id, a.name
ORDER  BY minutes DESC NULLS LAST, a.account_id ASC
LIMIT  20;

-- Depends on (from indexes.sql):
-- idx_plays_played_at ON plays (played_at) INCLUDE (user_id, play_duration_seconds) with added VACUUM ANALYZE plays

/* EXPLAIN findings · AFTER (fixed query + covering idx_plays_played_at)
   Node type on plays : Index Only Scan
   Index used         : idx_plays_played_at (covering)
   Note               : Index Cond on played_at (no DATE()), so the estimate is
                        now accurate (was ~6.5x low). Heap Fetches: 0, so it never
                        reads the plays table. Most of what's left is grouping
                        122,930 rows and hashing 50,012 accounts.

   Run 1: right after CREATE INDEX, no VACUUM ANALYZE
     Estimated rows   : 123,090
     Actual rows      : 122,930
     Buffers          : 992 (was ~23,494)
     Execution Time   : 78.7 ms (was 101.5 ms)

   Run 2: after VACUUM ANALYZE plays
     Estimated rows   : 129,340
     Actual rows      : 122,930
     Buffers          : 989 (was ~23,494)
     Execution Time   : 79.6 ms (was 101.5 ms, but longer than without VACUUM ANALYZE)
     Same plan and time; ANALYZE only moved the estimate. Heap Fetches was
     already 0 in run 1 because the table had been vacuumed earlier, and
     rebuilding an index doesn't undo that.
   Full output        : after_plan.txt (both runs)
*/
