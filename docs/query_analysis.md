# Query and Transaction Analysis

Sprint 3 written analysis. F2 and F3 (ACID Transactions) are by Maren, and F7 (Analysing Query Algorithms) is by Jackson.

## F2: Schedule and precedence graph

**Goal:** a user rates a song while a report averages it. Write the schedule, draw the precedence graph, and decide whether it is conflict-serializable.

### The two transactions

On the seed data, song 5 (Blinding Lights) has 4 ratings: user 1 gives 5.0, user 2 4.5, user 4 3.5 and user 5 4.0, so its average is 4.25.

- **T1 (rate):** user 4 changes their rating of song 5 from 3.5 to 5.0.
  `UPDATE RATING SET rating = 5.0 WHERE user_id = 4 AND song_id = 5;`
- **T2 (report):** a "song report" shows the average rating of song 5, then lists the ratings it came from. That is two statements:
  `SELECT AVG(rating) FROM RATING WHERE song_id = 5;`
  `SELECT user_id, rating FROM RATING WHERE song_id = 5;`

Let **A** be the RATING row (user 4, song 5). T1 doesn't touch the other three ratings of song 5, so they can't cause a conflict, and we leave them out of the schedule. The UPDATE has to find the row before it changes it, so T1 is r1(A) w1(A).

### The schedule

The user's rating arrives between the report's two statements:

| Time | T1 (rate) | T2 (report) | What T2 sees |
| --- | --- | --- | --- |
| 1 | | r2(A) (AVG) | A = 3.5, average 4.25 |
| 2 | r1(A) | | |
| 3 | w1(A) (A = 5.0) | | |
| 4 | commit | | |
| 5 | | r2(A) (list ratings) | A = 5.0 |
| 6 | | commit | |

S = r2(A); r1(A); w1(A); c1; r2(A); c2

### Precedence graph

Two operations conflict if they are from different transactions, use the same item, and at least one is a write. Each conflict gives an edge from the transaction that went first:

| Conflicting pair | Order in S | Edge |
| --- | --- | --- |
| r2(A) at time 1, w1(A) at time 3 | T2's read is first | T2 → T1 |
| w1(A) at time 3, r2(A) at time 5 | T1's write is first | T1 → T2 |
| r1(A) and either r2(A) | two reads | no edge |

```mermaid
graph LR
    T1 -- "w1(A) before r2(A) (time 3, 5)" --> T2
    T2 -- "r2(A) before w1(A) (time 1, 3)" --> T1
```

### Verdict

**Not conflict-serializable.** The graph has a cycle (T1 → T2 → T1), so S is not conflict-equivalent to either serial order:

- T1 then T2 would need T1's write before **both** of T2's reads, but T2's first read is before it.
- T2 then T1 would need **both** of T2's reads before T1's write, but T2's second read is after it.

You can see the problem in the report itself. It says the average is 4.25, then lists 5.0, 4.5, 5.0 and 4.0, which average 4.625. No serial order produces that report. This is a non-repeatable read: T2 reads A twice and gets two different committed values.

**Serializable alternative:** if the rating arrives before the report starts, or after both of its reads, the only edges go one way (T1 → T2 or T2 → T1). There is no cycle, so the schedule is equivalent to a serial order and the report is consistent. F3 shows how an isolation level gets the report that consistency without changing when the user is allowed to rate.

## F3: Isolation levels

**Goal:** run the F2 scenario in two sessions at the same time and pick the lowest isolation level for each transaction that still keeps the data consistent.

**Setup:** MySQL 8.0 with InnoDB, schema and seed loaded. Two terminals were connected at once: session A runs T1 (the rating) and session B runs T2 (the report). The exact steps to paste into each terminal are in `db/isolation_demo.sql`. MySQL's default is REPEATABLE READ, so each session sets its level with `SET SESSION TRANSACTION ISOLATION LEVEL ...` before it starts.

### Run 1: report at READ COMMITTED

| Step | Session A (T1, READ COMMITTED) | Session B (T2, READ COMMITTED) | Result in B |
| --- | --- | --- | --- |
| 1 | | `START TRANSACTION;` average of song 5 | 4.250, 4 ratings |
| 2 | `START TRANSACTION;` user 4's rating of song 5 → 5.0; `COMMIT;` | | |
| 3 | | list song 5's ratings | 5.0, 4.5, **5.0**, 4.0 |
| 4 | | average again; `COMMIT;` | **4.625** |

At READ COMMITTED every statement takes a new snapshot of committed data, so B's second statement sees A's commit. This is the F2 schedule happening for real: the report shows an average of 4.25 next to ratings that average 4.625.

![F3 run 1: READ COMMITTED](f3_run1.png)

### Run 2: report at REPEATABLE READ

| Step | Session A (T1, READ COMMITTED) | Session B (T2, REPEATABLE READ) | Result in B |
| --- | --- | --- | --- |
| 1 | | `START TRANSACTION;` average of song 5 | 4.250, 4 ratings |
| 2 | `START TRANSACTION;` user 4's rating of song 5 → 5.0; `COMMIT;` | | |
| 3 | | list song 5's ratings | 5.0, 4.5, **3.5**, 4.0 |
| 4 | | average again; `COMMIT;` | **4.250** |
| 5 | | average after the report ends | 4.625 |

At REPEATABLE READ InnoDB takes one snapshot at the transaction's first read and every later read in that transaction uses it. B's two reads agree with each other, so the report is the same as if T2 had run entirely before T1 (serial order T2, T1). A was never blocked: its UPDATE committed straight away, and B sees the new value as soon as the report ends (step 5).

![F3 run 2: REPEATABLE READ](f3_run2.png)

### Chosen isolation levels

| Transaction | What it does | Level | Why this level and not lower / higher |
| --- | --- | --- | --- |
| T1: rate a song (also `release_song` from F1 and `add_rating` from F6) | writes rows, reads nothing it reuses | **READ COMMITTED** | Its writes are safe at any level, because InnoDB locks every row it changes until commit. READ UNCOMMITTED would only change what it reads, and its reads (foreign key and duplicate checks) should never see another transaction's uncommitted song or user. Anything higher adds nothing, since it never reads the same data twice. |
| T2a: average of one song (one statement) | one SELECT | **READ COMMITTED** | A single statement always reads one consistent snapshot, so it can't see half of T1. READ UNCOMMITTED is too low: it could average in a rating that is later rolled back (a dirty read). |
| T2b: song report (average, then the ratings behind it) | two SELECTs that must agree | **REPEATABLE READ** | Run 1 shows READ COMMITTED gives a non-repeatable read. REPEATABLE READ fixes it (run 2). SERIALIZABLE is not needed: in MySQL it turns B's SELECTs into locking reads, so A's UPDATE has to wait for the report to finish (in our test it timed out with error 1205). A new rating of song 5 inserted mid-report (a phantom) doesn't affect B either, because the snapshot also hides rows inserted after it was taken. |

So the minimal levels are READ COMMITTED for the writers and for one-statement reads, and REPEATABLE READ only for a report that reads the same data more than once.

## F7: External memory estimate vs EXPLAIN ANALYZE

**Scope Note:** Dr. Chester removed the nested loop and block nested loop join cost formulas from being tested in the course Final, so this analysis uses the EM model itself (cost = number of blocks read) and compares a full scan of RATING with MySQL's real plan.

**Goal:** estimate the I/O cost of reading RATING using the external memory (EM) model and then compare it with what MySQL actually does when it runs the S2 query on the bulk data set.

### Setup

The database was loaded with `schemaV1.sql`, `seed.sql` and `load_bulk.sql` (F0), so RATING has 13,001 rows (23 from the seed plus 12,978 from the CSV). 

| Table | Rows (COUNT(*)) | avg_row_length | data_length |
| --- | --- | --- | --- |
| RATING | 13,001 | 41 bytes | 540,672 bytes |

### EM estimate

In the EM model, work in memory is free and each 4 KB block read from disk costs one unit, so the cost of reading a table is the number of blocks it fills.

- Tuples per block: 4096 / 41 ≈ 99 ratings per 4 KB block
- Blocks in RATING: B(RATING) = ⌈13,001 × 41 / 4096⌉ = ⌈533,041 / 4096⌉ = **131 blocks**

So a full sequential scan of RATING costs about **131 block I/Os**.

Checking that with the real storage size: 540,672 / 4096 = 132 blocks, which is almost the same as the estimate. The differences come from extra data that does not correspond to a rating tuple (briefly mentioned in lecture notes). MySQL stores data in 16 KB pages, not 4 KB, so the real table is 540,672 / 16,384 = **33 pages**, and a real scan reads about a quarter as many pages as the model's 4 KB blocks.

### What MySQL actually did

We ran the S2 query (average rating per album, not singles, at least 3 ratings) with `EXPLAIN ANALYZE`:

```sql
EXPLAIN ANALYZE
SELECT a.album_name,
       ROUND(AVG(r.rating), 2) AS avg_rating
FROM ALBUM a
JOIN TRACK t  ON t.album_id = a.album_id
JOIN RATING r ON r.song_id  = t.song_id
WHERE a.is_single = FALSE
GROUP BY a.album_id, a.album_name
HAVING COUNT(r.rating) >= 3
ORDER BY avg_rating DESC, a.album_name;
```

```
-> Sort: avg_rating DESC, a.album_name  (actual time=34..34 rows=7 loops=1)
    -> Filter: (`count(r.rating)` >= 3)  (actual time=32.9..32.9 rows=7 loops=1)
        -> Table scan on <temporary>  (actual time=32.9..32.9 rows=7 loops=1)
            -> Aggregate using temporary table  (actual time=32.9..32.9 rows=7 loops=1)
                -> Nested loop inner join  (cost=222 rows=1741) (actual time=0.668..22.8 rows=13001 loops=1)
                    -> Nested loop inner join  (cost=1.49 rows=1.88) (actual time=0.0407..0.0798 rows=14 loops=1)
                        -> Filter: (a.is_single = false)  (cost=1.05 rows=1) (actual time=0.0283..0.0373 rows=7 loops=1)
                            -> Table scan on a  (cost=1.05 rows=8) (actual time=0.0269..0.0319 rows=8 loops=1)
                        -> Index lookup on t using PRIMARY (album_id = a.album_id)  (cost=0.438 rows=1.88) (actual time=0.00416..0.00545 rows=2 loops=7)
                    -> Index lookup on r using song_id (song_id = t.song_id)  (cost=74.3 rows=929) (actual time=0.484..1.51 rows=929 loops=14)
```

Reading the plan from the bottom up:

| Step | What MySQL did | Rows |
| --- | --- | --- |
| Table scan on ALBUM, filter is_single = false | read all 8 albums, kept 7 | 7 |
| Index lookup on TRACK using PRIMARY (album_id) | about 2 tracks per album | 14 |
| Index lookup on RATING using song_id | once per track (loops = 14), about 929 ratings each | 13,001 |
| Aggregate using temporary table, filter, sort | group by album, apply HAVING, order | 7 |

The whole query took about 34 ms, and the RATING step about 23 ms.

### The gap between the estimate and the plan

MySQL did not scan RATING. For each of the 14 tracks it used the `song_id` index to jump straight to that song's ratings. But 14 lookups × about 929 ratings = 13,001 rows, which is the whole table. Almost every rating belongs to a song on a non-single album, so the query needs nearly all of RATING anyway, and the index doesn't skip much in the end. In the EM model this could cost more than a scan. `song_id` is a secondary index and does not contain the `rating` column, so for each match MySQL goes back to the table itself to read the rating. Those reads follow the order of the index, not the order stored on the disk. In the worst case each of the 13,001 rows is a separate block read, compared with 131 blocks for one sequential scan.

The real query is still fast because RATING is only about 528 KB, so it fits in MySQL's memory. After the first reads the blocks are already in memory, and in the EM model work in memory is free. The EM model assumes that every read goes to disk, which is true for a table larger than memory but not for ours in this case.

### Possible improvement

A covering index on `RATING(song_id, rating)` would hold the rating inside the index, so MySQL could read it straight from the index without going back to the table for each row. We did not add it, but it is the change we would test next on a table too large to fit in memory.
