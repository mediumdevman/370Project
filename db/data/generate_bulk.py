# Generates the F0 bulk data for SONG_LOG (written with AI assistance, see AI_USAGE.md).
# Deterministic: the same seed always produces the same files.
import csv, random

random.seed(370)

SEED_SONGS = [1, 2, 3, 4, 5, 6, 8, 9, 10, 11, 12, 13, 14, 15]  # song ids in seed.sql (7 was merged into 4)
FIRST = ["jack", "maren", "zack", "teo", "casey", "xavier", "don", "andrew",
         "daniel", "manny", "tanner", "anton", "nick", "cole", "otto", "oakley"]
N_USERS = 2000
FIRST_ID = 1001          # seed.sql uses user ids 1-5
HALF_STEPS = [x / 2 for x in range(1, 11)]   # 0.5 .. 5.0

users = [(FIRST_ID + i, f"{random.choice(FIRST)}{random.randint(1, 999)}") for i in range(N_USERS)]

ratings = []
for uid, _ in users:
    for sid in random.sample(SEED_SONGS, random.randint(3, 10)):
        ratings.append((uid, sid, random.choice(HALF_STEPS)))

# two deliberately bad rows at the end, so F0 can show LOAD DATA rejecting them
# each bad row breaks exactly one rule
rated_by_1002 = {sid for uid, sid, _ in ratings if uid == FIRST_ID + 1}
free_song = next(s for s in SEED_SONGS if s not in rated_by_1002)   # a real song user 1002 hasn't rated
bad = [(FIRST_ID, 99, 4.0),               # song 99 doesn't exist -> foreign key error 1452
       (FIRST_ID + 1, free_song, 6.0)]    # rating 6.0 breaks chk_rating_half_steps -> 3819

with open("users_bulk.csv", "w", newline="") as f:
    w = csv.writer(f, lineterminator="\n"); w.writerow(["user_id", "username"]); w.writerows(users)
with open("ratings_bulk.csv", "w", newline="") as f:
    w = csv.writer(f, lineterminator="\n"); w.writerow(["user_id", "song_id", "rating"]); w.writerows(ratings + bad)

print(f"users_bulk.csv: {len(users)} rows")
print(f"ratings_bulk.csv: {len(ratings)} valid + {len(bad)} bad = {len(ratings) + len(bad)} rows")
