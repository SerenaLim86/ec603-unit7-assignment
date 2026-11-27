/* ==========================================================================
   Report A · fixed query
   Report A—"Your Top Songs This Year"
   Shows one listener’s 20 most-played songs for 2025.
   Hint: look at how plays is filtered. Which index would let the database go
         straight to one listener’s plays for the year?
   ========================================================================== */
-- Original Report A query here (for reference).
SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
  AND  p.played_at >= '2025-01-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY s.song_id, s.title
ORDER  BY play_count DESC, s.song_id ASC
LIMIT  20;

-- remove index for pre-index EXPLAIN
DROP INDEX idx_plays_user_id_played_at;
CREATE INDEX idx_plays_user_id_played_at ON plays (user_id, played_at) INCLUDE (track_id);
VACUUM ANALYZE plays;

-- Run EXPLAIN (ANALYZE, BUFFERS) on any query against plays
EXPLAIN (ANALYZE, BUFFERS)
SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
  AND  p.played_at >= '2025-01-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY s.song_id, s.title
ORDER  BY play_count DESC, s.song_id ASC
LIMIT  20;

/* EXPLAIN findings · BEFORE (indexes: plays_pkey, idx_plays_played_at)
   Node type on plays : Parallel Seq Scan (2 workers + leader, loops=3)
   Index used         : none
   Estimated rows     : 4,168 per process  (~12,504 total)
   Actual rows        : 3,346.67 per process (10,040 total)
   Note               : 996,729 rows removed by filter per process. It reads all
                        3M rows to keep 10,040. Buffers ~21,984
                        (hit 15,486 + read 6,498). Execution Time: 111.1 ms
   Full output        : before_plan.txt
*/

-- Fixed Report A query: the query stays the same; the fix is the index.
SELECT s.song_id, s.title, COUNT(*) AS play_count
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
  AND  p.played_at >= '2025-01-01'
  AND  p.played_at <  '2026-01-01'
GROUP  BY s.song_id, s.title
ORDER  BY play_count DESC, s.song_id ASC
LIMIT  20;

-- Depends on (from indexes.sql):
-- idx_plays_user_id_played_at ON plays (user_id, played_at) INCLUDE (track_id)

/* EXPLAIN findings · AFTER (indexes: + idx_plays_user_id_played_at)
   Node type on plays : Index Only Scan
   Index used         : idx_plays_user_id_played_at
   Note               : Index Cond covers user_id = 1 and the 2025 range;
                        Heap Fetches: 0 in both runs.

   Run 1: right after CREATE INDEX
     Estimated rows   : 10,335
     Actual rows      : 10,040
     Buffers          : 54 (was ~21,984)
     Execution Time   : 7.1 ms (was 111.1 ms)

   Run 2: after VACUUM ANALYZE plays
     Estimated rows   : 9,160
     Actual rows      : 10,040
     Buffers          : 57 (was ~21,984)
     Execution Time   : 7.4 ms (was 111.1 ms)
     Same plan; ANALYZE refreshed the statistics, so the estimate moved
     (10,335 -> 9,160, both close to 10,040). The time didn't change: Heap
     Fetches was already 0, and both runs read the same ~52 index pages
     from disk.
   Full output        : after_plan.txt (both runs)
*/
