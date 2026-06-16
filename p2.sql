-- P2: all shows on a given date at a given theatre, with timings
-- change theatre_id and show_date to whatever you want

USE bookmyshow;

-- one row per show
SELECT
    t.theatre_name,
    sh.show_date,
    m.title AS movie,
    m.certificate,
    sh.language,
    sh.format,
    sc.screen_name,
    sc.experience,
    TIME_FORMAT(sh.show_time, '%h:%i %p') AS show_time
FROM movie_show AS sh
JOIN screen  AS sc ON sc.screen_id  = sh.screen_id
JOIN theatre AS t  ON t.theatre_id  = sc.theatre_id
JOIN movie   AS m  ON m.movie_id    = sh.movie_id
WHERE t.theatre_id = 1
  AND sh.show_date = '2023-04-25'
ORDER BY m.title, sh.show_time;

-- same thing but one row per movie with all timings together, like the app shows it
SELECT
    m.title AS movie,
    CONCAT(sh.language, ', ', sh.format) AS language_format,
    m.certificate,
    GROUP_CONCAT(TIME_FORMAT(sh.show_time, '%h:%i %p') ORDER BY sh.show_time SEPARATOR '  |  ') AS show_timings
FROM movie_show AS sh
JOIN screen  AS sc ON sc.screen_id = sh.screen_id
JOIN theatre AS t  ON t.theatre_id = sc.theatre_id
JOIN movie   AS m  ON m.movie_id   = sh.movie_id
WHERE t.theatre_id = 1
  AND sh.show_date = '2023-04-25'
GROUP BY m.movie_id, m.title, sh.language, sh.format, m.certificate
ORDER BY MIN(sh.show_time);
