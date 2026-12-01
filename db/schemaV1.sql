CREATE DATABASE IF NOT EXISTS SONG_LOG;
USE SONG_LOG;

CREATE TABLE USER (
    user_id int PRIMARY KEY,
    username varchar(128) NOT NULL,
    CONSTRAINT chk_username_not_blank CHECK (CHAR_LENGTH(TRIM(username)) > 0)
);

CREATE TABLE GENRE (
	genre_id int PRIMARY KEY,
    genre_name varchar(128) NOT NULL UNIQUE,
    parent_genre_id int, 
    FOREIGN KEY (parent_genre_id) REFERENCES GENRE(genre_id) ON DELETE RESTRICT, 
    CONSTRAINT chk_genre_name_not_blank CHECK (CHAR_LENGTH(TRIM(genre_name)) > 0),
    CONSTRAINT chk_genre_different_parent CHECK (parent_genre_id != genre_id) 
);

CREATE TABLE ARTIST (
    artist_id int PRIMARY KEY,
    artist_name varchar(120) NOT NULL,
    CONSTRAINT chk_artist_name_not_blank CHECK (CHAR_LENGTH(TRIM(artist_name)) > 0)
);

CREATE TABLE ALBUM (
	album_id int PRIMARY KEY,
	album_name varchar(128) NOT NULL,
    made_by int NOT NULL,
    release_date date,
    is_single boolean NOT NULL DEFAULT FALSE,
    FOREIGN KEY (made_by) REFERENCES ARTIST(artist_id) ON DELETE RESTRICT,
    CONSTRAINT chk_album_name_not_blank CHECK (CHAR_LENGTH(TRIM(album_name)) > 0)
);

CREATE TABLE SONG (
    song_id int PRIMARY KEY,
    song_name varchar(128) NOT NULL,
    length int NOT NULL,
    genre_id int,
    FOREIGN KEY (genre_id) REFERENCES GENRE (genre_id) ON DELETE SET NULL,
    CONSTRAINT chk_song_name_not_blank CHECK (CHAR_LENGTH(TRIM(song_name)) > 0),
    CONSTRAINT chk_song_length_positive CHECK (length > 0)
);

CREATE TABLE SONG_ARTIST (
    song_id int NOT NULL,
    artist_id int NOT NULL,
    role ENUM('primary', 'featured') NOT NULL DEFAULT 'primary',
    PRIMARY KEY (song_id, artist_id),
    FOREIGN KEY (song_id) REFERENCES SONG (song_id) ON DELETE CASCADE,
    FOREIGN KEY (artist_id) REFERENCES ARTIST (artist_id) ON DELETE RESTRICT
);

CREATE TABLE TRACK(
	album_id INT,
	track_number INT,
	song_id INT NOT NULL,
	PRIMARY KEY (album_id, track_number),
	UNIQUE (album_id, song_id),
	FOREIGN KEY (album_id) REFERENCES ALBUM (album_id) ON DELETE CASCADE,
	FOREIGN KEY (song_id) REFERENCES SONG (song_id) ON DELETE RESTRICT,
	CONSTRAINT chk_track_number_positive CHECK (track_number > 0)
);

CREATE TABLE RATING (
    user_id int,
    song_id int,
    rating float NOT NULL,
    PRIMARY KEY (user_id, song_id),
    FOREIGN KEY (user_id) REFERENCES USER (user_id) ON DELETE CASCADE,
    FOREIGN KEY (song_id) REFERENCES SONG (song_id) ON DELETE CASCADE,
    CONSTRAINT chk_rating_half_steps CHECK (rating BETWEEN 0.5 AND 5.0 AND rating * 2 = FLOOR(rating * 2))
);

CREATE TABLE FOLLOWS (
    follower_id int NOT NULL,
    followed_id int NOT NULL,
    followed_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    PRIMARY KEY (follower_id, followed_id),
    FOREIGN KEY (follower_id) REFERENCES USER(user_id) ON DELETE CASCADE,
    FOREIGN KEY (followed_id) REFERENCES USER(user_id) ON DELETE CASCADE,
    CONSTRAINT chk_no_self_follow CHECK (follower_id <> followed_id)
);

-- S7 release date cant be in the future (CURDATE not allowed in a CHECK)
DELIMITER //
CREATE TRIGGER trg_album_date_insert BEFORE INSERT ON ALBUM
FOR EACH ROW
BEGIN
    IF NEW.release_date > CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'release_date cannot be in the future';
    END IF;
END//

CREATE TRIGGER trg_album_date_update BEFORE UPDATE ON ALBUM
FOR EACH ROW
BEGIN
    IF NEW.release_date > CURDATE() THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'release_date cannot be in the future';
    END IF;
END//

-- TA feedback: block cycles in the genre hierarchy (A->B->A)
CREATE TRIGGER trg_genre_parent_update BEFORE UPDATE ON GENRE
FOR EACH ROW
BEGIN
	DECLARE cur INT DEFAULT NEW.parent_genre_id;
    WHILE cur IS NOT NULL DO
		IF cur = NEW.genre_id THEN 
			SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'a genre cannot be its own ancestor';
        END IF; 
        -- a subquery returns NULL if the parent doesn't exist, so the loop stops and the FK check then gives 1452
        -- (SELECT ... INTO leaves cur unchanged when no row is found, which looped forever)
        SET cur = (SELECT parent_genre_id FROM GENRE WHERE genre_id = cur);
    END WHILE; 
END//

DELIMITER ;
