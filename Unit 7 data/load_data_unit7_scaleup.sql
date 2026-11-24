-- ============================================================================
-- EX 603 · Data load · Unit 7 scale-up (Performance Sprint)
-- ============================================================================
-- Run AFTER:
--   1. music_streaming_DDL_unit4.sql
--   2. load_data_music_streaming_unit4.sql
--
-- What it adds (the original rows are not changed):
--   accounts     +50,000  listener accounts, account_id 1001–51000
--   listeners    +50,000  about 30% premium
--   plays     +3,000,000  play_id 1001–3001000, from 2024-01-01 to 2025-12-31
--
-- Shape of the new plays:
--   - A few listeners play a lot and most play a little.
--   - Listener 1 (jsmith) gets 20,000 plays: use user_id = 1 for Reports A and C.
--   - Plays are spread evenly over 2024 and 2025, so one month is about 4% of the table.
--   - About 5% of plays have a NULL duration, like the original data.
--
-- Run time: about 1–3 minutes on a laptop. Disk: about 300–400 MB.
-- Run it with auto-commit ON in DataGrip (VACUUM cannot run inside a transaction).
--
-- To go back to the original small dataset, rerun
-- load_data_music_streaming_unit4.sql (it truncates every table and reloads).
-- ============================================================================

-- Same random numbers for every student, so everyone gets the same data.
SELECT setseed(0.603);

BEGIN;

-- ----------------------------------------------------------------------------
-- 1. Listener accounts · account_id 1001–51000
-- ----------------------------------------------------------------------------
INSERT INTO accounts (account_id, name, email, joined_date)
SELECT g,
       'listener_' || g,
       'listener_' || g || '@example.com',
       DATE '2023-01-01' + floor(random() * 700)::int
FROM generate_series(1001, 51000) AS g;

INSERT INTO listeners (account_id, subscription_tier)
SELECT g,
       CASE WHEN random() < 0.30 THEN 'premium' ELSE 'free' END
FROM generate_series(1001, 51000) AS g;

-- ----------------------------------------------------------------------------
-- 2. Plays · play_id 1001–3001000
--    user_id : every 150th play goes to listener 1 (20,000 plays);
--              the rest are skewed toward lower account_ids (power 2),
--              so a few listeners are heavy and most are light.
--    track_id: one of the 27 songs (301–327), skewed toward lower ids.
--    played_at: any time from 2024-01-01 to 2025-12-31.
-- ----------------------------------------------------------------------------
INSERT INTO plays (play_id, user_id, track_id, played_at, play_duration_seconds)
SELECT 1000 + g,
       CASE WHEN g % 150 = 0 THEN 1
            ELSE 1001 + floor(50000 * power(random(), 2))::int
       END,
       301 + floor(27 * power(random(), 1.5))::int,
       TIMESTAMP '2024-01-01' + random() * INTERVAL '730 days',
       CASE WHEN random() < 0.05 THEN NULL
            ELSE 30 + floor(random() * 300)::int
       END
FROM generate_series(1, 3000000) AS g;

COMMIT;

-- ----------------------------------------------------------------------------
-- 3. Refresh statistics and the visibility map
--    (needed for accurate plans and for index-only scans)
-- ----------------------------------------------------------------------------
VACUUM ANALYZE accounts;
VACUUM ANALYZE listeners;
VACUUM ANALYZE plays;

-- ----------------------------------------------------------------------------
-- 4. Check the load. Expected (approximately):
--   accounts         50,012
--   listeners        50,008
--   plays         3,000,226
--   user 1 plays     ~20,000 (about 10,000 in 2025)
--   Dec 2025 plays  ~127,000
-- ----------------------------------------------------------------------------
SELECT 'accounts'  AS table_name, COUNT(*) FROM accounts
UNION ALL SELECT 'listeners', COUNT(*) FROM listeners
UNION ALL SELECT 'plays',     COUNT(*) FROM plays
UNION ALL SELECT 'user 1 plays', COUNT(*) FROM plays WHERE user_id = 1
UNION ALL SELECT 'Dec 2025 plays', COUNT(*) FROM plays
          WHERE played_at >= '2025-12-01' AND played_at < '2026-01-01';

SELECT MIN(played_at), MAX(played_at) FROM plays;
