# BookMyShow — Theatre Show Listing (DB Design)

Database design for the BookMyShow flow shown in the reference screen: **pick a
theatre → pick one of the next 7 dates → see every show running that day with
its timings**.

| Deliverable | File |
|---|---|
| **P1** — create tables + sample rows | [`p1.sql`](p1.sql) |
| **P2** — list shows for a date+theatre | [`p2.sql`](p2.sql) |

All SQL is verified on **MySQL 8.0** (see [How to run](#how-to-run)).

---

## 1. Entities & attributes

| Entity | Attributes | Notes |
|---|---|---|
| **theatre** | `theatre_id` (PK), `theatre_name`, `city`, `locality` | A cinema property, e.g. *PVR: Nexus*. |
| **screen** | `screen_id` (PK), `theatre_id` (FK), `screen_name`, `total_seats`, `experience` | An auditorium inside a theatre. `experience` = *4K ATMOS / 4K Dolby 7.1 / Playhouse 4K* — a property of the **physical screen**. |
| **movie** | `movie_id` (PK), `title`, `certificate`, `duration_minutes`, `release_date` | `certificate` (U/UA/A) is set by the censor board, so it depends only on the movie. |
| **movie_show** | `show_id` (PK), `movie_id` (FK), `screen_id` (FK), `show_date`, `show_time`, `language`, `format`, `base_price` | ONE screening. `language` & `format` (2D/3D) are chosen per screening. |

> The screening table is named `movie_show` because `SHOW` is a reserved word
> in MySQL — keeping the name quote-free makes the SQL portable.

### Relationships

```
theatre 1──< screen 1──< movie_show >──1 movie

  theatre   has many   screen
  screen    has many   movie_show         (one screen runs many shows over a day)
  movie     has many   movie_show         (one film plays in many shows)
```

A theatre is reached from a show **through** its screen
(`movie_show.screen_id → screen.theatre_id`); the theatre is deliberately **not**
copied onto every show (that would be a 3NF violation — see below).

---

## 2. Table structures

See [`p1.sql`](p1.sql) for the full DDL. Summary:

| Table | Primary key | Unique / alternate key | Foreign keys |
|---|---|---|---|
| `theatre` | `theatre_id` | (`theatre_name`,`city`,`locality`) | — |
| `screen` | `screen_id` | (`theatre_id`,`screen_name`) | `theatre_id → theatre` |
| `movie` | `movie_id` | (`title`,`release_date`) | — |
| `movie_show` | `show_id` | (`screen_id`,`show_date`,`show_time`) | `movie_id → movie`, `screen_id → screen` |

---

## 3. Normalization (1NF → BCNF)

**1NF — atomic values, no repeating groups.**
Every column holds a single value. The multiple showtimes a movie has on a day
are **rows** in `movie_show`, not a comma-list in one column. ✔

**2NF — no partial dependency on part of a composite key.**
Every table's primary key is a single column (`*_id`), so no non-key attribute
can depend on *part* of the key. ✔

**3NF — no transitive dependency (non-key → non-key).**
The risky one is theatre data on a show. We do **not** store `theatre_id` (or
`experience`) on `movie_show`; both are reached via `screen`. If `theatre_id`
lived on `movie_show`, then `screen_id → theatre_id` would be a transitive
dependency. By routing through `screen` we avoid it. Likewise `certificate`
sits on `movie` (depends on the film), not on the show. ✔

**BCNF — every determinant is a candidate key.**
Checked per table:

| Table | Candidate keys | Every functional determinant is a candidate key? |
|---|---|---|
| `theatre` | `theatre_id`; (`name`,`city`,`locality`) | Yes |
| `screen` | `screen_id`; (`theatre_id`,`screen_name`) | Yes |
| `movie` | `movie_id`; (`title`,`release_date`) | Yes |
| `movie_show` | `show_id`; (`screen_id`,`show_date`,`show_time`) | Yes |

For `movie_show` the only two ways to uniquely identify a row are the surrogate
`show_id` and the natural key "a screen can run exactly one show per time slot"
(`screen_id`,`show_date`,`show_time`). No other attribute determines another, so
**every determinant is a candidate key → BCNF**. ✔

---

## 4. Sample rows (excerpt)

Full inserts in [`p1.sql`](p1.sql). They reproduce the
reference screen (PVR, 25 Apr) and add a 2nd date and 2nd theatre so the P2
filters are provably doing work.

**movie**

| movie_id | title | certificate | duration_minutes | release_date |
|---|---|---|---|---|
| 1 | Dasara | UA | 156 | 2023-03-30 |
| 2 | Kisi Ka Bhai Kisi Ka Jaan | UA | 145 | 2023-04-21 |
| 3 | Tu Jhoothi Main Makkaar | UA | 156 | 2023-03-08 |
| 4 | Avatar: The Way of Water | UA | 192 | 2022-12-16 |

**movie_show** (PVR = screens 1–6, on 2023-04-25)

| show_id | movie_id | screen_id | show_date | show_time | language | format |
|---|---|---|---|---|---|---|
| 1 | 1 | 3 | 2023-04-25 | 12:15 | Telugu | 2D |
| 2 | 2 | 4 | 2023-04-25 | 13:00 | Hindi | 2D |
| 3 | 2 | 1 | 2023-04-25 | 16:10 | Hindi | 2D |
| … | … | … | … | … | … | … |
| 8 | 4 | 6 | 2023-04-25 | 13:15 | English | 3D |

---

## 5. P2 — shows for a date + theatre

[`p2.sql`](p2.sql) has two forms. The grouped form mirrors the
UI (one row per movie, timings collapsed). Verified output for
`theatre_id = 1`, `show_date = '2023-04-25'`:

```
+---------------------------+-----------------+-------------+----------------------------------------------------+
| movie                     | language_format | certificate | show_timings                                       |
+---------------------------+-----------------+-------------+----------------------------------------------------+
| Dasara                    | Telugu, 2D      | UA          | 12:15 PM                                           |
| Kisi Ka Bhai Kisi Ka Jaan | Hindi, 2D       | UA          | 01:00 PM | 04:10 PM | 07:20 PM | 08:20 PM | 10:50 PM|
| Avatar: The Way of Water  | English, 3D     | UA          | 01:15 PM                                           |
| Tu Jhoothi Main Makkaar   | Hindi, 2D       | UA          | 01:55 PM                                           |
+---------------------------+-----------------+-------------+----------------------------------------------------+
```

The per-showtime form additionally returns the screen and its experience
(4K ATMOS / 4K Dolby 7.1 / Playhouse 4K) for each individual show.

---

## How to run

```bash
# any MySQL 8.0 instance
mysql -u root -p < p1.sql   # creates tables + sample rows
mysql -u root -p < p2.sql   # runs the listing query
```

Or with Docker (no local MySQL needed):

```bash
docker run --name bms -e MYSQL_ROOT_PASSWORD=test -p 3306:3306 -d mysql:8.0
docker exec -i bms mysql -uroot -ptest         < p1.sql
docker exec -i bms mysql -uroot -ptest --table < p2.sql
```
