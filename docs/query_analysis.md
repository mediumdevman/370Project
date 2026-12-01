# Query and Transaction Analysis

Sprint 3 written analysis. F2 and F3 (ACID Transactions) are by Maren, and F7 (Analysing Query Algorithms) is by Jackson.

## F2: Schedule and precedence graph

*(Maren: the rate-while-averaging schedule, its precedence graph, and whether it is conflict-serializable.)*

## F3: Isolation levels

*(Maren: the two-session READ COMMITTED vs REPEATABLE READ demo, and the table of each transaction's isolation level and why.)*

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

Checking that with the real storage size: 540,672 / 4096 = 132 blocks, which is almost the same as the estimate. The differences come from extra data that does not correspond to a rating ruple (breifly mentioned in lecture notes). MySQL stores data in 16 KB pages, not 4 KB, so the real table is 540,672 / 16,384 = **33 pages**, and a real scan reads about a quarter as many pages as the model's 4 KB blocks.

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

The real query is still fast because RATING is only about 528 KB, so it fits in MySQL's memory. After the first reads the blocks are already in memory, and in the EM model work in memory is free. The EM model assumes that every read goes to disk, which is true for a table larger than memory but not for ours in this case. \

### Possible improvement

A covering index on `RATING(song_id, rating)` would hold the rating inside the index, so MySQL could read it straight from the index without going back to the table for each row. We did not add it, but it is the change we would test next on a table too large to fit in memory.
