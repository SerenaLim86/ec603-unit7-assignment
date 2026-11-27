-- ============================================================================
-- Unit 7 · indexes kept
-- Every CREATE INDEX kept, with no overlapping indexes and one line of
-- reasoning each.
-- ============================================================================
-- Class demo check
-- double check 3,000,226 
SELECT COUNT(*) FROM plays;

-- check play-pkey & idx_played_at list
SELECT indexname FROM pg_indexes 
WHERE tablename = 'plays';

-- no index on track_id
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*) FROM plays
WHERE track_id = 327;

-- build a sorted copy of track_id
CREATE INDEX idx_demo_track ON plays (track_id);
ANALYZE plays;

-- remove demo index not to impact my own reports
DROP INDEX idx_demo_track;

-- ============================================================================
-- TODO: add each index you are keeping, one per block, like this:
-- Reason: <one line explaining which report it serves and why>
-- CREATE INDEX idx_<table>_<columns> ON <table> (<columns>);

-- Reason: Report B (after removing DATE()) finds December by played_at and reads user_id + play_duration_seconds from the index (Index Only Scan); replaces the plain starting-point index.
CREATE INDEX idx_plays_played_at ON plays (played_at) INCLUDE (user_id, play_duration_seconds);

-- Reason: Reports A and C jump to one user_id, then a played_at range/newest-first; track_id is INCLUDE so both are Index Only Scans.
CREATE INDEX idx_plays_user_id_played_at ON plays (user_id, played_at) INCLUDE (track_id);

-- ============================================================================
-- Starting point for the sprint
SELECT indexname 
FROM pg_indexes 
WHERE tablename = 'plays'; -- what exists now?
CREATE INDEX IF NOT EXISTS idx_plays_played_at ON plays (played_at);
ANALYZE plays;


