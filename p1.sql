-- P1: create the tables + a few sample rows (mysql 8)
-- the screening table is called movie_show because SHOW is a reserved word in mysql

DROP DATABASE IF EXISTS bookmyshow;
CREATE DATABASE bookmyshow CHARACTER SET utf8mb4 COLLATE utf8mb4_0900_ai_ci;
USE bookmyshow;

-- ---------- tables ----------

-- a cinema property, eg PVR Nexus
CREATE TABLE theatre (
    theatre_id    INT UNSIGNED   NOT NULL AUTO_INCREMENT,
    theatre_name  VARCHAR(120)   NOT NULL,
    city          VARCHAR(80)    NOT NULL,
    locality      VARCHAR(120)   NOT NULL,
    PRIMARY KEY (theatre_id),
    UNIQUE KEY uq_theatre (theatre_name, city, locality)
) ENGINE=InnoDB;

-- a hall inside a theatre. atmos/dolby/4k is a property of the hall, so it stays here
CREATE TABLE screen (
    screen_id     INT UNSIGNED   NOT NULL AUTO_INCREMENT,
    theatre_id    INT UNSIGNED   NOT NULL,
    screen_name   VARCHAR(60)    NOT NULL,
    total_seats   SMALLINT UNSIGNED NOT NULL,
    experience    VARCHAR(40)    NOT NULL DEFAULT 'Standard',
    PRIMARY KEY (screen_id),
    UNIQUE KEY uq_screen_in_theatre (theatre_id, screen_name),
    CONSTRAINT fk_screen_theatre
        FOREIGN KEY (theatre_id) REFERENCES theatre (theatre_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- the film. certificate (U/UA/A) belongs to the film itself
CREATE TABLE movie (
    movie_id          INT UNSIGNED  NOT NULL AUTO_INCREMENT,
    title             VARCHAR(150)  NOT NULL,
    certificate       ENUM('U','UA','A','S') NOT NULL,
    duration_minutes  SMALLINT UNSIGNED NOT NULL,
    release_date      DATE          NOT NULL,
    PRIMARY KEY (movie_id),
    UNIQUE KEY uq_movie (title, release_date)
) ENGINE=InnoDB;

-- one screening: a movie on a screen at a date+time
-- not storing theatre_id here, we get it from the screen
-- a screen can only run one show per slot, hence the unique key
CREATE TABLE movie_show (
    show_id     BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    movie_id    INT UNSIGNED    NOT NULL,
    screen_id   INT UNSIGNED    NOT NULL,
    show_date   DATE            NOT NULL,
    show_time   TIME            NOT NULL,
    language    VARCHAR(40)     NOT NULL,
    format      ENUM('2D','3D','4DX','IMAX 2D','IMAX 3D') NOT NULL DEFAULT '2D',
    base_price  DECIMAL(7,2)    NOT NULL,
    PRIMARY KEY (show_id),
    UNIQUE KEY uq_screen_slot (screen_id, show_date, show_time),
    KEY idx_show_lookup (show_date, screen_id),
    CONSTRAINT fk_show_movie
        FOREIGN KEY (movie_id)  REFERENCES movie (movie_id)
        ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT fk_show_screen
        FOREIGN KEY (screen_id) REFERENCES screen (screen_id)
        ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE=InnoDB;

-- ---------- sample rows ----------
-- same shows as the reference screen + an extra date and theatre so the P2 filters actually matter

-- theatres
INSERT INTO theatre (theatre_id, theatre_name, city, locality) VALUES
    (1, 'PVR: Nexus (Forum Mall)', 'Bengaluru', 'Koramangala'),
    (2, 'INOX: Garuda Mall',       'Bengaluru', 'Magrath Road');

-- screens
INSERT INTO screen (screen_id, theatre_id, screen_name, total_seats, experience) VALUES
    (1, 1, 'Audi 1',    220, '4K ATMOS'),
    (2, 1, 'Audi 2',    200, '4K Dolby 7.1'),
    (3, 1, 'Audi 3',    180, 'Standard'),
    (4, 1, 'Audi 4',    160, 'Standard'),
    (5, 1, 'Audi 5',    160, 'Standard'),
    (6, 1, 'Playhouse',  40, 'Playhouse 4K'),
    (7, 2, 'Screen 1',  240, '4K ATMOS'),
    (8, 2, 'Screen 2',  180, 'Standard');

-- movies
INSERT INTO movie (movie_id, title, certificate, duration_minutes, release_date) VALUES
    (1, 'Dasara',                     'UA', 156, '2023-03-30'),
    (2, 'Kisi Ka Bhai Kisi Ka Jaan',  'UA', 145, '2023-04-21'),
    (3, 'Tu Jhoothi Main Makkaar',    'UA', 156, '2023-03-08'),
    (4, 'Avatar: The Way of Water',   'UA', 192, '2022-12-16');

-- pvr shows on 25 apr (this is what the screenshot shows)
INSERT INTO movie_show (movie_id, screen_id, show_date, show_time, language, format, base_price) VALUES
    (1, 3, '2023-04-25', '12:15:00', 'Telugu',  '2D', 190.00),
    (2, 4, '2023-04-25', '13:00:00', 'Hindi',   '2D', 200.00),
    (2, 1, '2023-04-25', '16:10:00', 'Hindi',   '2D', 320.00),
    (2, 1, '2023-04-25', '19:20:00', 'Hindi',   '2D', 340.00),
    (2, 2, '2023-04-25', '20:20:00', 'Hindi',   '2D', 330.00),
    (2, 2, '2023-04-25', '22:50:00', 'Hindi',   '2D', 300.00),
    (3, 5, '2023-04-25', '13:55:00', 'Hindi',   '2D', 210.00),
    (4, 6, '2023-04-25', '13:15:00', 'English', '3D', 450.00);

-- pvr but a different date, should not show up in the 25 apr query
INSERT INTO movie_show (movie_id, screen_id, show_date, show_time, language, format, base_price) VALUES
    (2, 1, '2023-04-26', '15:30:00', 'Hindi',   '2D', 320.00),
    (4, 6, '2023-04-26', '19:00:00', 'English', '3D', 450.00);

-- different theatre, same date, should not show up either
INSERT INTO movie_show (movie_id, screen_id, show_date, show_time, language, format, base_price) VALUES
    (2, 7, '2023-04-25', '18:00:00', 'Hindi',   '2D', 280.00),
    (1, 8, '2023-04-25', '11:30:00', 'Telugu',  '2D', 180.00);
