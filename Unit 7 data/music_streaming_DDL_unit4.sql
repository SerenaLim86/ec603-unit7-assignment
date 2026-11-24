-- ============================================================================
-- EX 603 · Data and Algorithms for Scalable Systems
-- Music Streaming schema · Units 2–4
-- Unit 4 adds: plays and purchases
-- ============================================================================

DROP TABLE IF EXISTS purchases CASCADE;
DROP TABLE IF EXISTS plays CASCADE;
DROP TABLE IF EXISTS song_artists CASCADE;
DROP TABLE IF EXISTS songs CASCADE;
DROP TABLE IF EXISTS albums CASCADE;
DROP TABLE IF EXISTS playlists CASCADE;
DROP TABLE IF EXISTS listeners CASCADE;
DROP TABLE IF EXISTS artists CASCADE;
DROP TABLE IF EXISTS accounts CASCADE;

CREATE TABLE accounts
(
    account_id  INT,
    name        VARCHAR(100) NOT NULL,
    email       VARCHAR(255) NOT NULL,
    joined_date DATE         NOT NULL,
    PRIMARY KEY (account_id),
    UNIQUE (email)
);

-- An account can be an artist, a listener, or both.
CREATE TABLE artists (
    account_id  INT          PRIMARY KEY,
    bio         TEXT,
    formed_year INT,
    label       VARCHAR(256),
    CHECK (formed_year >= 1900 AND formed_year <= 2100),
    CHECK (label IS NULL OR formed_year IS NOT NULL),
    FOREIGN KEY (account_id) REFERENCES accounts(account_id) ON DELETE CASCADE
);

CREATE TABLE listeners (
    account_id        INT         PRIMARY KEY,
    subscription_tier VARCHAR(32) NOT NULL DEFAULT 'free',
    CHECK (subscription_tier IN ('free', 'premium')),
    FOREIGN KEY (account_id) REFERENCES accounts(account_id) ON DELETE CASCADE
);

CREATE TABLE playlists (
    playlist_id INT,
    account_id INT NOT NULL,
    name VARCHAR(100) NOT NULL,
    created_date DATE NOT NULL,
    PRIMARY KEY (playlist_id),
    FOREIGN KEY (account_id) REFERENCES accounts(account_id)
);

CREATE TABLE albums(
    album_id INT,
    account_id INT NOT NULL,
    TITLE varchar(255) NOT NULL,
    release_year int,
    PRIMARY KEY (album_id),
    FOREIGN KEY (account_id) REFERENCES artists(account_id)
);

CREATE TABLE songs (
  song_id INT,
  albums_id INT NOT NULL,
  title VARCHAR(64) NOT NULL,
  duration_seconds INT NOT NULL,
  track_number INT NOT NULL,
  PRIMARY KEY (song_id),
  FOREIGN KEY (albums_id) REFERENCES albums(album_id) ON DELETE CASCADE
);

CREATE TABLE song_artists (
    song_id INT NOT NULL,
    account_id INT NOT NULL,
    role VARCHAR(20) NOT NULL
        CHECK (role IN ('primary', 'featured', 'producer')),
    PRIMARY KEY (song_id, account_id),
    FOREIGN KEY (song_id) REFERENCES songs(song_id),
    FOREIGN KEY (account_id) REFERENCES artists(account_id)
);


-- ============================================================================
-- Added in Unit 4
-- ============================================================================

-- One row every time a listener plays a song.
-- user_id holds the listener's account_id; track_id holds the song's song_id.
-- play_duration_seconds is NULL when the app did not record how long
-- the play lasted.
CREATE TABLE plays (
    play_id               INT       PRIMARY KEY,
    user_id               INT       NOT NULL,
    track_id              INT       NOT NULL,
    played_at             TIMESTAMP NOT NULL,
    play_duration_seconds INT,
    CHECK (play_duration_seconds >= 0),
    FOREIGN KEY (user_id)  REFERENCES listeners(account_id),
    FOREIGN KEY (track_id) REFERENCES songs(song_id)
);

-- One row every time a listener buys a song.
CREATE TABLE purchases (
    purchase_id  INT           PRIMARY KEY,
    user_id      INT           NOT NULL,
    track_id     INT           NOT NULL,
    purchased_at TIMESTAMP     NOT NULL,
    price        NUMERIC(5, 2) NOT NULL,
    CHECK (price > 0),
    FOREIGN KEY (user_id)  REFERENCES listeners(account_id),
    FOREIGN KEY (track_id) REFERENCES songs(song_id)
);
