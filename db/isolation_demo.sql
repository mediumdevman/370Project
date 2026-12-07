-- Sprint 3 F3: two sessions at once, READ COMMITTED vs REPEATABLE READ.
-- Not run in one go: open two terminals and paste each step into the one shown.
--   Terminal A (rater):  mysql -u root -p SONG_LOG
--   Terminal B (report): mysql -u root -p SONG_LOG
-- Song 5 starts with ratings 5.0, 4.5, 3.5, 4.0 (average 4.25).

-- ===== Run 1: report at READ COMMITTED =====

-- [A] step 0
UPDATE RATING SET rating = 3.5 WHERE user_id = 4 AND song_id = 5;
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;

-- [B] step 1
SET SESSION TRANSACTION ISOLATION LEVEL READ COMMITTED;
START TRANSACTION;
SELECT ROUND(AVG(rating), 3) AS avg_rating, COUNT(*) AS n
FROM RATING WHERE song_id = 5;                          -- 4.250, 4

-- [A] step 2
START TRANSACTION;
UPDATE RATING SET rating = 5.0 WHERE user_id = 4 AND song_id = 5;
COMMIT;

-- [B] step 3
SELECT user_id, rating FROM RATING WHERE song_id = 5 ORDER BY user_id;   -- user 4: 5.0
SELECT ROUND(AVG(rating), 3) AS avg_rating
FROM RATING WHERE song_id = 5;                          -- 4.625
COMMIT;

-- ===== Run 2: report at REPEATABLE READ =====

-- [A] step 0
UPDATE RATING SET rating = 3.5 WHERE user_id = 4 AND song_id = 5;

-- [B] step 1
SET SESSION TRANSACTION ISOLATION LEVEL REPEATABLE READ;
START TRANSACTION;
SELECT ROUND(AVG(rating), 3) AS avg_rating, COUNT(*) AS n
FROM RATING WHERE song_id = 5;                          -- 4.250, 4

-- [A] step 2
START TRANSACTION;
UPDATE RATING SET rating = 5.0 WHERE user_id = 4 AND song_id = 5;
COMMIT;

-- [B] step 3
SELECT user_id, rating FROM RATING WHERE song_id = 5 ORDER BY user_id;   -- user 4: still 3.5
SELECT ROUND(AVG(rating), 3) AS avg_rating
FROM RATING WHERE song_id = 5;                          -- still 4.250
COMMIT;
SELECT ROUND(AVG(rating), 3) AS avg_rating
FROM RATING WHERE song_id = 5;                          -- 4.625 after the report ends

-- [A] last step: put the seed value back so queries.sql still matches
UPDATE RATING SET rating = 3.5 WHERE user_id = 4 AND song_id = 5;