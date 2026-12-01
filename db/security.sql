-- run as root after schemaV1.sql and seed.sql
USE SONG_LOG;

DROP USER IF EXISTS 'reader'@'localhost', 'writer'@'localhost', 'admin'@'localhost';
CREATE USER 'reader'@'localhost' IDENTIFIED BY 'reader_pw';
CREATE USER 'writer'@'localhost' IDENTIFIED BY 'writer_pw';
CREATE USER 'admin'@'localhost' IDENTIFIED BY 'admin_pw';

-- F5 song averages without user_id
CREATE OR REPLACE VIEW public_song_ratings AS
SELECT s.song_id, s.song_name,
       ROUND(AVG(r.rating), 2) AS avg_rating,
       COUNT(r.rating) AS num_ratings
FROM SONG s
LEFT JOIN RATING r ON r.song_id = s.song_id
GROUP BY s.song_id, s.song_name;

-- F6 the only way writer can add a rating
DROP PROCEDURE IF EXISTS add_rating;
DELIMITER //
CREATE PROCEDURE add_rating(IN p_user_id INT, IN p_song_id INT, IN p_rating DECIMAL(2,1))
BEGIN
    INSERT INTO RATING (user_id, song_id, rating)
    VALUES (p_user_id, p_song_id, p_rating)
    ON DUPLICATE KEY UPDATE rating = p_rating;
END//
DELIMITER ;

-- F4 reader sees the catalogue and the view, not RATING, USER or FOLLOWS
GRANT SELECT ON SONG_LOG.SONG TO 'reader'@'localhost';
GRANT SELECT ON SONG_LOG.ALBUM TO 'reader'@'localhost';
GRANT SELECT ON SONG_LOG.ARTIST TO 'reader'@'localhost';
GRANT SELECT ON SONG_LOG.GENRE TO 'reader'@'localhost';
GRANT SELECT ON SONG_LOG.TRACK TO 'reader'@'localhost';
GRANT SELECT ON SONG_LOG.SONG_ARTIST TO 'reader'@'localhost';
GRANT SELECT ON SONG_LOG.public_song_ratings TO 'reader'@'localhost';

-- writer can read everything but only add ratings through add_rating
GRANT SELECT ON SONG_LOG.* TO 'writer'@'localhost';
GRANT EXECUTE ON PROCEDURE SONG_LOG.add_rating TO 'writer'@'localhost';

GRANT ALL PRIVILEGES ON SONG_LOG.* TO 'admin'@'localhost';

SHOW GRANTS FOR 'reader'@'localhost';
SHOW GRANTS FOR 'writer'@'localhost';
SHOW GRANTS FOR 'admin'@'localhost';

-- demo, log in as each user with mysql -u <user> -p SONG_LOG
-- F4 reader: SELECT * FROM RATING;  -> 1142
-- F4 reader: INSERT INTO GENRE (genre_id, genre_name) VALUES (99, 'Shoegaze');  -> 1142
-- F4 root:   GRANT INSERT ON SONG_LOG.GENRE TO 'reader'@'localhost';  then the insert works
-- F4 root:   REVOKE INSERT ON SONG_LOG.GENRE FROM 'reader'@'localhost';  then 1142 again
-- F5 reader: SELECT * FROM public_song_ratings;  -> works, no user_id
-- F5 root:   UPDATE public_song_ratings SET avg_rating = 5 WHERE song_id = 1;  -> 1288 not updatable
-- F6 writer: INSERT INTO RATING VALUES (5, 1, 4.0);  -> 1142
-- F6 writer: CALL add_rating(5, 1, 4.0);  -> works, then CALL add_rating(5, 1, 2.0) to put it back
-- F6 writer: CALL add_rating('1; DROP TABLE RATING', 3, 4.0);  -> 1265, RATING still has 23 rows
