-- ============================================================================
-- Unit 7 · indexes kept
-- Every CREATE INDEX kept, with no overlapping indexes and one line of
-- reasoning each.
-- ============================================================================

-- TODO: add each index you are keeping, one per block, like this:
-- Reason: <one line explaining which report it serves and why>
-- CREATE INDEX idx_<table>_<columns> ON <table> (<columns>);


SELECT indexname 
FROM pg_indexes 
WHERE tablename = 'plays'; -- what exists now?
CREATE INDEX IF NOT EXISTS idx_plays_played_at ON plays (played_at);
ANALYZE plays;
