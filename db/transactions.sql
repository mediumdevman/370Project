-- Sprint 3 F1: a song release (SONG + SONG_ARTIST + TRACK) in one transaction.

USE SONG_LOG;

DROP PROCEDURE IF EXISTS release_song;

DELIMITER //
CREATE PROCEDURE release_song(
    IN p_song_id      INT,
    IN p_song_name    VARCHAR(128),
    IN p_length       INT,
    IN p_genre_id     INT,
    IN p_artist_id    INT,
    IN p_album_id     INT,
    IN p_track_number INT
)
BEGIN
    -- on any error: undo everything, then pass the error on
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    START TRANSACTION;
        INSERT INTO SONG (song_id, song_name, length, genre_id)
            VALUES (p_song_id, p_song_name, p_length, p_genre_id);
        INSERT INTO SONG_ARTIST (song_id, artist_id, role)
            VALUES (p_song_id, p_artist_id, 'primary');
        INSERT INTO TRACK (album_id, track_number, song_id)
            VALUES (p_album_id, p_track_number, p_song_id);
    COMMIT;
END//
DELIMITER ;

-- Before: 14 songs, 14 song_artists, 15 tracks
SELECT (SELECT COUNT(*) FROM SONG)        AS songs,
       (SELECT COUNT(*) FROM SONG_ARTIST) AS song_artists,
       (SELECT COUNT(*) FROM TRACK)       AS tracks;

-- 1. Without a transaction: track 2 on 1989 is taken, so the song is left with no album
INSERT INTO SONG (song_id, song_name, length, genre_id) VALUES (16, 'Bad Blood', 211, 1);
INSERT INTO TRACK (album_id, track_number, song_id) VALUES (1, 2, 16);   -- ERROR 1062
SELECT s.song_id, s.song_name
FROM SONG s LEFT JOIN TRACK t ON t.song_id = s.song_id
WHERE t.song_id IS NULL;                                                 -- 16 Bad Blood
DELETE FROM SONG WHERE song_id = 16;

-- 2. Same mistake in the transaction: everything rolls back
CALL release_song(16, 'Bad Blood', 211, 1, 1, 1, 2);                     -- ERROR 1062
SELECT (SELECT COUNT(*) FROM SONG)        AS songs,                      -- 14
       (SELECT COUNT(*) FROM SONG_ARTIST) AS song_artists,               -- 14
       (SELECT COUNT(*) FROM TRACK)       AS tracks;                     -- 15

-- 3. Free track number: all three rows commit
CALL release_song(16, 'Bad Blood', 211, 1, 1, 1, 8);
SELECT (SELECT COUNT(*) FROM SONG)        AS songs,                      -- 15
       (SELECT COUNT(*) FROM SONG_ARTIST) AS song_artists,               -- 15
       (SELECT COUNT(*) FROM TRACK)       AS tracks;                     -- 16

-- Clean up so the Sprint 2 expected outputs still match
DELETE FROM TRACK WHERE song_id = 16;
DELETE FROM SONG  WHERE song_id = 16;   -- SONG_ARTIST row goes with it (CASCADE)