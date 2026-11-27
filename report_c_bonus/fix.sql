/* ==========================================================================
   Report C · fixed query
   Bonus Report C: "Your Recent Listening"
   Optional. Shows one listener’s 50 most recent plays.
   Hint: this query needs only three columns from plays (user_id, played_at,
         track_id). Could one index you already built hold all of them?
   ========================================================================== */
-- Original Report C query here (for reference).
SELECT p.played_at, s.title
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
ORDER  BY p.played_at DESC
LIMIT  50;

-- remove index for pre-index EXPLAIN
-- DROP INDEX idx_plays_user_id_played_at;

DROP INDEX idx_plays_user_id_played_at;
CREATE INDEX idx_plays_user_id_played_at ON plays (user_id, played_at) INCLUDE (track_id);
VACUUM ANALYZE plays;

-- Run EXPLAIN (ANALYZE, BUFFERS) on any query against plays
EXPLAIN (ANALYZE, BUFFERS)
SELECT p.played_at, s.title
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
ORDER  BY p.played_at DESC
LIMIT  50;

/* EXPLAIN findings · BEFORE (indexes: plays_pkey, idx_plays_played_at)
   Node type on plays : Index Scan Backward
   Index used         : idx_plays_played_at (the Report B index, not built for C)
   Estimated rows     : 18,201
   Actual rows        : 50 (stopped early because of LIMIT 50)
   Note               : It walks everyone's plays newest-first and throws away
                        other users (7,233 rows removed by filter), reading
                        the table for track_id. Buffers ~7,354 (hit 7,055 +
                        read 299). Execution Time: 56.9 ms
   Full output        : before_plan.txt
*/

-- Fixed Report C query: the query stays the same; the fix is the index.
SELECT p.played_at, s.title
FROM   plays p
JOIN   songs s ON s.song_id = p.track_id
WHERE  p.user_id = 1
ORDER  BY p.played_at DESC
LIMIT  50;

-- Depends on (from indexes.sql), the same index as Report A:
-- idx_plays_user_id_played_at ON plays (user_id, played_at) INCLUDE (track_id)

/* EXPLAIN findings · AFTER (indexes: + idx_plays_user_id_played_at)
   Node type on plays : Index Only Scan Backward
   Index used         : idx_plays_user_id_played_at
   Note               : Jumps straight to user 1's newest plays; all 3 columns
                        come from the index (Heap Fetches: 0), no sort step.
                        Buffers 44 (was ~7,354).

   Run 1: right after CREATE INDEX
     Estimated rows   : 19,701
     Actual rows      : 50 (stopped early because of LIMIT 50)
     Execution Time   : 1.6 ms (was 56.9 ms)

   Run 2: after VACUUM ANALYZE plays
     Estimated rows   : 21,702
     Actual rows      : 50 (stopped early because of LIMIT 50)
     Execution Time   : 0.8 ms (was 56.9 ms)
     Same plan and Buffers; ANALYZE refreshed the statistics (new estimate) and
     planning dropped from 1.8 ms to 0.3 ms.
   Full output        : after_plan.txt (both runs)
*/
