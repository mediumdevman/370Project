# SONG_LOG

Hello, 

This is a file to document the development of our CSC370 Database Project. It contains the rationale for our design choices, our sprint goals and our plan for the next sprint, and serves as a supplementary document to our videos. It is also a place for us to take notes.

## Team | Group 8

- Zachary Zhao, Maren Dunn, Jackson MacNeil

## Repo structure

- `db/schemaV1.sql` — SQL DDL for the relational schema used in our project
- `db/seed.sql` — sample data for demoing the schema
- `db/tests.sql` — tests for every constraint, ON DELETE rule and trigger
- `db/queries.sql` — Sprint 2 queries, each with its expected output in a comment
- `db/transactions.sql` — the `release_song` procedure, one atomic transaction for SONG, SONG_ARTIST and TRACK, with its rollback demo (F1)
- `db/isolation_demo.sql` — steps to paste into two terminals for the READ COMMITTED vs REPEATABLE READ demo (F3)
- `docs/erd.md` — entity-relationship diagram and design notes
- `docs/normalization.md` — functional dependency and BCNF reasoning
- `docs/requirements.md` — requirements and where each one shows up in the design
- `docs/design_quality.md` — design principles review and multiplicity assumptions
- `AI_USAGE.md` — disclosure of generative AI use on this project
- `db/security.sql` — users, privileges, the public_song_ratings view and the add_rating procedure (F4-F6)
- `db/load_bulk.sql` and `db/data/` — bulk CSV data and the script that loads it (F0)
- `docs/query_analysis.md` — transaction and query analysis (F2, F3, F7)


## Sprint status



### Sprint 0 (done)

**Goals:**

- Demonstrate conceptual + relational schema design (Data Architecture
competency, Level 2)
- Build a complete ERD and implement it as a normalized (BCNF) relational
database with SQL DDL

### Sprint 1 (done)

**Goals:**

- Introduce a weak entity set 'Tracks' that enables us to determine the order of tracks on an album. This is a weak entity set because the songID and albumID both have meaning, but track# is nothing unless it is paired with an album. 
  - Update ERD to include this double boxed table and its relationship with the Album table (double diamond). In this case Track# is the partial key. 
  - Update the DDL to include the changes in the ERD
  - Decide if the Song Table needs to include album_ID or if we can just give it Track# and then use a new relationship to determine a song's album.
- If we learn of ways to enforce data restrictions, update the SchemaV1.sql file to include these restrictions. 
- Design a 'Follows' table that could model different Roles and M:M relationships in our database. We will use Roles, which connect conceptual logic (an ARD element). We will use a composite primary key that consists of two unique user_ids. 
  - Update the ERD to include the new table and relationships (Between tables and the user themselves)
  - Update the DDL to reflect the ERD changes
  - Test sample data and edge cases  
  - Introduce/Code a check that makes sure a user cannot follow themselves or the same person multiple times.
- Check our ERD and DDL against the 'good design' principles in the textbook/lecture. 
  - Check against faithfulness, avoiding redundancy, simplicity, correct relationships. 
  - If we find our ERD fails any of these conditions we will make changes so that moving forward it does not.
  - Also checking any new elements of our ERD/DDL against these qualities.
- Finally make sure that any and all new tables have clear FDs and are in BCNF.

**TA feedback from Sprint 0:**

- Have at least 8 tables
- State the assumptions behind our multiplicities
- Decide what happens on delete for every foreign key
- Write down our functional dependencies

**Status:** all goals met.

- TRACK weak entity added, SONG no longer stores album_id so a song can be on many albums (`db/schemaV1.sql`, `docs/erd.md`, `docs/ERDv2.png`)
- FOLLOWS added with follower and followed roles, self follows and duplicate follows are blocked
- New CHECK constraints (names can't be blank, length > 0, track number > 0) and ON DELETE rules on every foreign key, all tested in `db/tests.sql`
- Design review and multiplicity assumptions in `docs/design_quality.md`
- FDs and BCNF proofs for TRACK and FOLLOWS in `docs/normalization.md`
- 8 tables total

### Sprint 2 (done)

**Current limitation:** SONG_LOG can store and protect data, but it can't answer a single question a user would ask. After Sprint 1 there are 8 tables, constraints and tests, and zero queries. A rule from Sprint 1 also can't be enforced with a CHECK (release date not in the future). Genres are flat, so there is no way to say one genre is a sub-genre of another.

**Plan:** one setup goal, plus one goal for each module competency in Complex SQL Queries and Advanced SQL. Queries go in `db/queries.sql` with the expected output in a comment, and trigger tests go in `db/tests.sql`.

| # | Competency | Goal | How we measure it |
| --- | --- | --- | --- |
| S1 | Setup (conceptual design, roles) | **Sub-genres.** Add a `parent_genre_id` column to GENRE that points to another genre (e.g. Alternative Rock under Rock). Add 3 sub-genres to the seed and update the ERD. | Seed loads with 3 sub-genres; a sub-genre with a parent that doesn't exist is rejected |
| S2 | **Uses aggregation:** Creates an aggregation query with FD attributes and both WHERE and HAVING | Average rating per album: GROUP BY album_id and also show album_name (album_id → album_name), WHERE not a single, HAVING at least 3 ratings | Returns 5 albums: DAMN. 4.67, After Hours 4.25, Nevermind 4.25, Pablo Honey 4.17, 1989 3.70 |
| S3 | **Uses sub-queries:** Creates a sub-query to aggregate aggregations with existential condition | Average of the album averages, counting only albums where EXISTS a 5.0 rating | Returns 4.21 over 5 albums |
| S4 | **Uses SQL DML:** Inserts and deletes data based on complex query predicates | INSERT ... SELECT: user 5 follows every user they don't already follow. DELETE: remove ratings of songs that have no genre. | FOLLOWS goes from 8 to 10 rows, RATING from 23 to 22 |
| S5 | **Accelerates queries with indexes:** Accelerates a query or a uniqueness check with EXPLAIN and a non-primary index | Index on SONG(song_name) for searching by title | EXPLAIN goes from type ALL (14 rows) to type ref |
| S6 | **Simplifies queries:** Simplifies a complex query by converting a sub-query into a (outer?) join | "Songs nobody has rated" with NOT IN, then rewritten as a LEFT JOIN ... IS NULL (add 1 unrated song to the seed) | Both return the same song |
| S7 | **Uses triggers:** Enforces consistency by adding triggers to queries | One trigger that stops an album's release date being in the future (a CHECK couldn't do this in Sprint 1) | Inserting a future date fails, today's date works |
| S8 | **Embraces ternary logic:** Incorporate NULL's into queries with ternary predicate logic | Show how the NULL genre on song 14 changes results | `genre_id <> 1` returns 8 songs, adding `OR genre_id IS NULL` returns 9; COUNT(*) 14 vs COUNT(genre_id) 13 |

**Velocity:** we met all 8 Sprint 1 goals, and these 8 are smaller: most are a single query, so this is a realistic size.

**TA feedback from Sprint 1:**

- Requirements make every design choice checkable, and the design meets them
- Track as a weak entity lets a song appear on many albums while being stored once
- 8 tables meets the size expectation
- Every foreign key has a considered ON DELETE rule
- Strong CHECK constraints, and Follows has role names with followed_at on the relationship
- Suggestion: if a song appears on a compilation album released by a different artist, who is that song's artist in our design, and is that what our system should say?

**Response to the TA suggestion:** in our Sprint 1 design a song had no artist of its own. Its artist came from the album it was on (SONG → TRACK → ALBUM.made_by), so a song on a compilation by a different artist would show the compilation's artist, and a song on both its original album and a compilation would have had two artists. That is not what the system should say, so we fixed it. We added a `SONG_ARTIST` table (the Performed by relationship) that links each song to its own artist(s), with a `role` of primary or featured. `ALBUM.made_by` stays and now means the album artist, the credit for the release as a whole, so a compilation's album artist can differ from each song's artist. Features and collaborations on a song are now possible. An album still has only one album artist, and the schema can't require every song to have at least one artist (the song has to exist before its credit), so that is listed as a known limitation in `docs/requirements.md`.

**Status:**

- S1 met: `parent_genre_id` on GENRE with RESTRICT and a CHECK against self-parenting, 3 sub-genres in the seed, missing parent (1452) and self-parent (3819) rejected in `db/tests.sql`, ERD updated (`docs/ERDv3.jpg`)
- S2 met: 5 albums with WHERE (not a single) and HAVING (at least 3 ratings): DAMN. 4.67, After Hours 4.25, Nevermind 4.25, Pablo Honey 4.17, 1989 3.70
- S3 met: 4.21 over 5 albums
- S4 met: INSERT ... SELECT and DELETE in `db/queries.sql`
- S5 met: index on SONG(song_name); EXPLAIN goes from type ALL (14 rows) to type ref (2 rows)
- S6 met: NOT IN and LEFT JOIN ... IS NULL both return Anyone Can Play Guitar
- S7 met: triggers on insert and update of ALBUM.release_date, tested in `db/tests.sql`
- S8 met: 8 vs 9 songs, COUNT(*) 14 vs COUNT(genre_id) 13
- TA suggestion addressed: `SONG_ARTIST(song_id, artist_id, role)` with primary key (song_id, artist_id), a song's credits deleted with the song (CASCADE) and an artist who is still credited can't be deleted (RESTRICT). Every song is seeded with its artist, and the constraints and delete rules are tested in `db/tests.sql`. Added R23 to `docs/requirements.md`, the BCNF proof in `docs/normalization.md`, and findings 6-8 in `docs/design_quality.md`
- 9 tables total

### Sprint 3 (this submission)

**Current limitation:** SONG_LOG only works for one trusted user. Anyone connected can change any table, a change that takes more than one statement can be left half done, and with 14 songs we can't tell whether a query is actually efficient.

**Plan:** one setup goal, plus goals for each module competency in ACID Transactions, Basic Security and Analysing Query Algorithms. Transaction and query work goes in `db/queries.sql`, users, views and procedures in `db/security.sql`, and written analysis in `docs/query_analysis.md`.

| # | Competency | Goal | How we measure it |
| --- | --- | --- | --- |
| F0 | Setup (loads data from CSV without loss) | Generate a CSV of users and ratings and load it with `LOAD DATA` | Row counts after loading match the CSV line counts. If a row breaks a constraint it is rejected |
| F1 | **ACID:** batches queries into atomic transactions | A song release feature: insert a SONG and its TRACK in one transaction, ROLLBACK if the track insert fails | If we force an error (like a duplicate track#) SONG's row count is unchanged |
| F2 | **ACID:** identifies non-serializable schedules | A user rates a song while a report averages it. Write the schedule, draw the precedence graph, decide if it's conflict-serializable | Graph and verdict in `docs/query_analysis.md` |
| F3 | **ACID:** selects minimal isolation levels | Two of us access the database at the same time and make changes that will affect the other's query. We can make changes using `READ COMMITTED` and `REPEATABLE READ` to correct isolation levels to ensure data integrity | Screenshots of both sessions, plus a table giving each transaction's isolation level and why |
| F4 | **Security:** privileges and the effect of revoking them | Make 3 users `reader`, `writer`, `admin` with GRANTs. This will enable us to have roles, as right now if you have access to the DB you are at the root and can do anything. We will REVOKE one privilege and show the effect | `reader`'s INSERT fails with error 1142, and works again after a GRANT |
| F5 | **Security:** views that regulate access | View `public_song_ratings` (song, average, count) that hides user_id; `reader` can only read the view | `reader` can SELECT the view but gets 1142 on RATING; show whether an UPDATE through the view reaches the base table |
| F6 | **Security:** stored procedures robust to SQL injection | Procedure `add_rating(user, song, rating)`; `writer` gets EXECUTE only, no direct INSERT | Passing `'1; DROP TABLE RATING'` fails safely; RATING still exists with the same row count |
| F7 | **Query algorithms:** estimates the cost of physical operators | Estimate the cost of scanning RATING with the lecture's external memory (EM) model, then compare with `EXPLAIN ANALYZE` of the S2 query on the bulk data from F0 | Estimate and measured plan side by side in `docs/query_analysis.md`, with any difference explained |

**Velocity:** we met all 8 Sprint 2 goals. F0, F3, F6 and F7 need more setup than a single query, so F1–F5 are core and F0, F6 and F7 are stretch.

**Status:**

- F0 met: `db/data/users_bulk.csv` (2,000 users) and `db/data/ratings_bulk.csv` (12,980 rows) loaded with `db/load_bulk.sql` using `LOAD DATA LOCAL INFILE ... IGNORE`. 2,000 users and 12,978 ratings loaded, and the 2 bad rows were rejected with warnings 1452 (song 99 doesn't exist) and 3819 (rating 6.0). Totals are 2,005 users and 13,001 ratings, matching the seed plus the CSV
- F1 met: procedure `release_song` in `db/transactions.sql` inserts the SONG, its SONG_ARTIST credit and its TRACK in one transaction, with an EXIT HANDLER that rolls back and re-raises the error. Releasing 'Bad Blood' as track 2 of 1989 (already Blank Space) fails with 1062 and SONG, SONG_ARTIST and TRACK stay at 14, 14 and 15 rows. Without the transaction the same mistake leaves an orphaned song with no album. As track 8 it commits all three rows. We put it in its own file instead of `db/queries.sql` (as the plan said) so the Sprint 2 expected outputs stay the same, and the script removes the song again at the end
- F2 met: schedule r2(A); r1(A); w1(A); c1; r2(A); c2 for a report that averages song 5 and then lists its ratings while user 4 changes theirs. The precedence graph has a cycle (T2 → T1 → T2), so it is not conflict-serializable, and the report shows 4.25 next to ratings that average 4.625. Written up in `docs/query_analysis.md`
- F3 met: two sessions at once (`db/isolation_demo.sql`). At READ COMMITTED the report's second read sees the new rating (4.25 then 4.625); at REPEATABLE READ both reads give 4.25 and the rating still commits straight away. Chosen levels: READ COMMITTED for writers and one-statement reads, REPEATABLE READ for the two-statement report, and not SERIALIZABLE because it makes the UPDATE wait for the report. Table and screenshots in `docs/query_analysis.md`
- F7 met (reduced scope): EM-model estimate of 131 blocks (4 KB) to scan RATING, cross-checked against 132 blocks and 33 InnoDB 16 KB pages, compared with `EXPLAIN ANALYZE` of the S2 query on the bulk data (14 index lookups on `song_id`, 13,001 rows, about 34 ms) in `docs/query_analysis.md`. The join cost formulas (NLJ and BNLJ) were removed from the course final, so we used the EM model itself instead
- F4 met: `reader`, `writer` and `admin` in `db/security.sql`. reader's INSERT into GENRE fails with 1142, works after `GRANT INSERT`, and fails with 1142 again after `REVOKE`
- F5 met: view `public_song_ratings` (song, average, number of ratings, no user_id). reader can SELECT the view but gets 1142 on RATING. An UPDATE through the view fails with 1288 (not updatable) because it uses AVG and GROUP BY, so no change can reach RATING through it
- F6 met: procedure `add_rating(user, song, rating)`, writer has EXECUTE only so a direct INSERT gets 1142. `CALL add_rating('1; DROP TABLE RATING', 3, 4.0)` fails with 1265 because the input is bound to an INT parameter, and RATING still has 23 rows
- TA suggestion addressed: genre cycles (A parent of B, B parent of A) are now blocked by the trigger `trg_genre_parent_update`, see finding 9 in `docs/design_quality.md`

### Sprint 4 (next, hypothetical)

**Current limitation:** we can measure a query after it runs (F7), but we can't predict its cost beforehand or explain why MySQL picked a plan, so our indexes are still chosen by trial and error (Data Analytics level 4 in the course-level competencies on Brightspace: optimising queries to map onto efficient physical operators). F7 only covered a full scan of RATING, not index lookups, inserts or other plans for the same query. We also have no way to get the data back after a crash (Back-end Engineering level 1: ACID behaviour, which includes restoring a database from a log).

**Plan:** one goal per module competency in Analysing Query Algorithms, plus one carried over course-level competency. Written analysis goes in `docs/query_analysis.md`, and every estimate is checked against MySQL on the bulk data from F0 (13,001 ratings).

| # | Competency | Goal | How we measure it |
| --- | --- | --- | --- |
| P1 | **Applies the external memory model:** analyses lookup and range query I/O's in a B+-tree using the I/O model | Work out the fan-out and height of the B+-tree for the `song_id` index on RATING, then estimate the I/O's for a lookup (`song_id = 8`) and a range query (`song_id BETWEEN 8 AND 10`) | Estimates written next to a full scan (131 blocks from F7). EXPLAIN uses the index for both queries, and the rows it reads (`Handler_read_next` after `FLUSH STATUS`) match the estimated number of matching ratings |
| P2 | **Understands index design:** analyses basic insert query I/O's in a B+-tree using the I/O model | Estimate the I/O's for inserting the 12,978 bulk ratings with 0, 1 and 2 secondary indexes on RATING (including leaf splits) | Estimate table in the doc, then time `db/load_bulk.sql` with 0, 1 and 2 indexes. The ordering of the times matches the ordering of the estimates |
| P3 | **Converts SQL to plans:** enumerates equivalent logical query plans from a SQL query | Draw the naive logical plan for the S2 query (average rating per album) and derive 3 equivalent plans with algebraic rules (different join order, selection pushed down, projection pushed down) | Each plan is written as a SQL query (with `STRAIGHT_JOIN` to force the join order) and all 4 return the same rows as S2 on the seed: DAMN. 4.67, After Hours 4.25, Nevermind 4.25, Pablo Honey 4.17, 1989 3.70 |
| P4 | **Optimises physical queries:** analyses the physical plan efficacy of pushing selections through joins | Add a selective filter to S2 (only ratings of 4.5 or more) and estimate the I/O's and intermediate result sizes with the filter applied before vs after the joins | Estimated intermediate sizes are within 2x of the `rows` in `EXPLAIN ANALYZE`, and the doc says which plan MySQL picked and why |
| P5 | **Back-end level 1 (carried over):** can manually restore a database from a log file | Turn on the binary log, make some ratings, drop RATING, then rebuild it from a backup plus `mysqlbinlog` | RATING's row count and a checksum (`CHECKSUM TABLE RATING`) match the values taken before the drop |

Anything from Sprint 3 that was missed carries over as well, before these.

**Velocity:** P1 to P4 are written analysis on data we already have plus a few short queries, so they are core. P5 needs server configuration, so it is stretch. This is 5 goals instead of 8 because the estimates take longer to check than a single query.

### Beyond this course

How each of us plans to keep building the course-level competencies after CSC 370, and how we would measure it.

The levels come from the course-level competencies on Brightspace. Each competency has numbered levels, and the course works up through them:

- **Back-end Engineering** level 1 is ACID behaviour (transactions, serializable schedules, restoring from a log). Level 2 is a multi-user database (privileges and revoking them, views for privacy, isolation levels). Level 3 is a robust data access API (stored procedures, protection against SQL injection, ORMs, closing connections properly, pushing logic into the database).
- **Data Analytics** goes from level 1 (basic SQL) to level 4 (optimising queries for efficient physical operators, e.g. choosing indexes from the query plan).
- **Data Modelling** goes from level 1 (storing data in tables) to level 4 (designing real-world databases with privacy, access patterns and extensibility in mind).

**Zachary:** I want to keep working on Back-end Engineering, since that is where I reached level 2 this term (F4 privileges and F5 views, plus isolation levels in F3) and only touched level 3 (F6, a stored procedure that is safe from SQL injection). The next step is putting a small app in front of SONG_LOG, or a database in a co-op or personal project, where the app connects as a limited user like `writer` instead of root and only calls stored procedures or parameterised queries. I would measure it with the level 3 list: no SQL in the app is built by joining strings, every connection is closed when it's done, and I can point to at least one piece of logic I moved into the database instead of the app code. For Data Analytics, I'd check slow queries in that project with EXPLAIN before adding indexes, and keep a short note of the estimate vs the real plan, the way we did in F7.

**Jackson:** Over this project I worked mostly on the data model and on checking how queries actually run: the TRACK weak entity (Sprint 1), sub-genres with a recursive relationship and the trigger that blocks genre cycles (Sprint 2 S1 and the TA feedback), the index on song titles with EXPLAIN before and after (S5), loading bulk data from CSV (F0), and comparing an external memory estimate with EXPLAIN ANALYZE (F7). That puts me around level 3 in Data Modelling and level 3 in Data Analytics, with a first look at level 4 through F7. Next I want to build up Back-end Engineering and the query side that feeds front ends and data visualizations. In the new year I hope to work with UVic Online (through my position at Computer Help Desk) to develop their TeamDynamix data pipeline, which uses SQL and Azure Data Lakes to help senior staff members understand the IT needs of the school at large. There I want to practice level 2 and 3 Back-end Engineering properly: giving each part of the pipeline its own limited account instead of a shared admin login, using views so reports only see the columns they need, and using parameterised queries or stored procedures instead of building SQL from strings. For the front-end side, I want to write queries that return data already shaped for a dashboard (Data Analytics level 2), instead of reshaping it in application code. I also hope to learn how to connect SQL queries to Power BI and use them to create informative dashboards. I would measure it with checks like the ones we used here: no report or tool connects with admin rights, every slow query has an EXPLAIN on file with a note on what we changed, and each dashboard's query gives the expected numbers on a known test set before it goes live.

**Maren:** Most of my work was in Data Modelling and the ACID side of Back-end Engineering: the ERD, FOLLOWS and the TRACK weak entity in Sprint 1, the SONG_ARTIST relationship in answer to the TA's compilation question in Sprint 2, and transactions, schedules and isolation levels this sprint (F1 to F3). That puts me around level 3 in Data Modelling and at level 1 to 2 in Back-end Engineering. F3 changed how I think about a database: a query can be correct on its own and still give a wrong answer when someone else is using the data at the same time. To keep building on that, in any project with a database (other courses, co-op or my own projects) I want to write every change that touches more than one table as a transaction that rolls back on error, and pick an isolation level for each kind of transaction on purpose instead of leaving the default. I would measure it with checks like the ones we used here: for every multi-table change there is a test that forces it to fail halfway and shows nothing was left behind, and for every report that reads the same data twice I can say which level it runs at and show a two-session test where it stays consistent.

## Setup

```bash
mysql -u root -p < db/schemaV1.sql
mysql -u root -p < db/seed.sql
mysql -u root -p --force -vvv SONG_LOG < db/tests.sql
mysql -u root -p --force -vvv < db/transactions.sql   # F1: the two 1062 errors are part of the demo; F3 steps are in db/isolation_demo.sql
mysql -u root -p < db/security.sql          # F4-F6: run the demo steps in its comments before queries.sql
mysql -u root -p -vvv < db/queries.sql      # S4 changes data, so run it after the F6 demo

# F0/F7 bulk data: reload first so Sprint 2 expected outputs aren't affected
mysql -u root -p -e "SET GLOBAL local_infile = 1;"
mysql -u root -p -e "DROP DATABASE IF EXISTS SONG_LOG;"
mysql -u root -p < db/schemaV1.sql
mysql -u root -p < db/seed.sql
mysql -u root -p --local-infile=1 -vvv < db/load_bulk.sql
```
