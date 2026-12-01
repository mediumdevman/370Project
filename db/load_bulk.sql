USE SONG_LOG; -- mysql -u root -p --local-infile=1 < db/load_bulk.sql

LOAD DATA LOCAL INFILE 'db/data/users_bulk.csv'
IGNORE 
INTO TABLE USER
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(user_id, username);

LOAD DATA LOCAL INFILE 'db/data/ratings_bulk.csv'
IGNORE 
INTO TABLE RATING
FIELDS TERMINATED BY ','
LINES TERMINATED BY '\n'
IGNORE 1 LINES
(user_id, song_id, rating);

SHOW WARNINGS;

SELECT COUNT(*) FROM USER;     -- expect 2005 (5 seed + 2000 CSV)
SELECT COUNT(*) FROM RATING;   -- expect 13001 (23 seed + 12978 valid CSV rows)