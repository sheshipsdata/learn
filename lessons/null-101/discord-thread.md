━━━━━━━━ FORUM POST SETUP (not a message) ━━━━━━━━
Channel: #code-practice (forum)
Title: 🌱 Beginner 3 · NULL 101
Tags: Beginner, SQL, PySpark
Attach to the first message: beginner3-nulls-practice.ipynb
Then paste each REPLY below as its own message in the post, in order.

━━━━━━━━ FIRST MESSAGE (the post body) ━━━━━━━━
## 🌱 Beginner code practice 3: NULL 101 🕳️
**The bugs that don't throw errors**

**The problem:** NULL bugs don't crash anything. Your query runs, gives a confident number, and the number is wrong. Rows vanish from filters, averages quietly skip half your data, and labels turn into blanks.

Real example: in the DE Job Market Lakehouse, **150 of 355 postings had no pay listed.** Any "average salary" from that data is really "average salary *of the postings that list one*." Knowing that is half of working with real data.

**You'll learn:**
• why `= NULL` never matches, and what to use instead
• how NULL makes rows vanish from filters
• what `count` and `avg` do with NULLs
• `coalesce` and NULL-safe equals

📓 **Grab the notebook:** `beginner3-nulls-practice.ipynb` (attached). Works in any notebook with PySpark 3.5+ (Databricks, Fabric, Glue, EMR, Jupyter, Colab…).

⏱️ ~10 min 🧵

━━━━━━━━ REPLY 1 ━━━━━━━━
### 1️⃣ The idea in plain terms
**NULL means "unknown."** Not zero. Not an empty string. *Unknown.*

So anything you do with an unknown gives back an unknown:
• `NULL = 5` → NULL (is unknown equal to 5? 🤷)
• `NULL = NULL` → NULL (are two unknowns equal? also 🤷)
• `NULL + 10` → NULL

And `WHERE` only keeps rows where the condition is **true**. NULL isn't true, so those rows quietly disappear.

**Your toolbox:**
```
is it missing?     x IS NULL        F.col("x").isNull()
is it there?       x IS NOT NULL    F.col("x").isNotNull()
use a default      coalesce(x, 'unknown')
NULL-safe equal    x <=> 'CA'       F.col("x").eqNullSafe("CA")
```

━━━━━━━━ REPLY 2 ━━━━━━━━
### 2️⃣ Worked example: Trap 1, `= NULL` never matches
8 postings: 3 have no pay, 2 have no state, 1 has no level.
```
WHERE pay_min = NULL       → 0 rows
WHERE pay_min IS NULL      → 3 rows
F.col('pay_min') == None   → 0 rows
F.col('pay_min').isNull()  → 3 rows
```
No error, just 0 rows. If you ever get 0 rows from a filter you *know* should match, check for `= NULL` first.

━━━━━━━━ REPLY 3 ━━━━━━━━
### Trap 2: "not CA" loses the unknowns
"Every posting that isn't in California":
```
state <> 'CA'                   → g-101 g-105 u-107 s-108
state IS NULL OR state <> 'CA'  → g-101 l-102 g-105 z-106 u-107 s-108
NOT state <=> 'CA'              → (same 6)
```
`l-102` and `z-106` have no state. Is `NULL <> 'CA'` true? It's **unknown**, so `WHERE` drops them. Are they in California? We don't know, so they're not *known* to be. You almost always want them.

`<=>` (PySpark: `eqNullSafe`) is **NULL-safe equals**: it treats NULL like a normal value, so `NULL <=> 'CA'` is **false** and `NULL <=> NULL` is **true**.

━━━━━━━━ REPLY 4 ━━━━━━━━
### Trap 3: counts and averages skip NULLs
```python
postings.agg(
    F.count("*").alias("rows"),
    F.count("pay_min").alias("with_pay"),
    F.avg("pay_min").alias("avg_pay_min_of_listed"))
```
```
rows  with_pay  pct_with_pay  avg_pay_min_of_listed
8     5         62.5          118400.0
```
• `count(*)` counts **rows**
• `count(column)` counts **non-NULL values**
• `avg` only uses **known** values

"Average min pay is $118,400" is true **for the 5 postings that list pay**. Say that part out loud in your dashboards!

━━━━━━━━ REPLY 5 ━━━━━━━━
### Trap 4: math and text
```
uid    pay_spread  concat      concat_ws
g-101  30000       Acme - VA   Acme - VA
l-102  NULL        NULL        Bolt
w-104  NULL        Dyno - CA   Dyno - CA
```
`pay_max - pay_min` is NULL if either side is. `concat` returns NULL if **any** piece is NULL. `concat_ws` (concat **w**ith **s**eparator) skips the NULL pieces.

### The fix: `coalesce`
`coalesce(a, b, c)` = the first one that isn't NULL.
```python
F.coalesce("state", F.lit("unknown"))   # l-102 → unknown
```
✅ Great for labels. ⚠️ Careful with numbers: replacing missing pay with `0` drags the average down and makes it a lie.

**Also good to know:** `groupBy` puts all NULLs in **their own group**, and ascending sorts put NULLs **first**. Use `asc_nulls_last()` / `ORDER BY x ASC NULLS LAST` to push them to the end.

━━━━━━━━ REPLY 6 ━━━━━━━━
### 3️⃣ Your turn: plays with gaps 🎧
Notebook **Part 3**: 8 plays, some with no `genre`, `minutes` or `device`.

1. **`no_device_count`**: how many plays have no device? (a Python number)
2. **`not_phone`**: every play **not known to be on a phone**. No-device plays count! Just `play_id`.
3. **`genre_minutes`**: total minutes per genre. Missing genre → `"unknown"`. A genre whose plays all have no minutes shows **0.0**, not NULL. Most minutes first.
4. **`pct_with_genre`**: percent of plays that have a genre, rounded to 1 decimal

Replace every `TODO`, run the ✅ check. Post a ✅ when you pass!

━━━━━━━━ REPLY 7 ━━━━━━━━
### 💡 Hints
||1. `isNull()`, then `.count()`||
||2. Only getting 3 rows? `device <> 'phone'` drops the NULL devices. See Trap 2 above.||
||3. Two `coalesce`s: one on the genre label **before** grouping, one on the sum **after**. The sum of only NULLs is NULL!||
||4. `count("genre")` skips NULLs; `count("*")` doesn't.||

### 🎯 Expected
||```
1: 2
2: p02 p04 p05 p06 p08
3: unknown 10.5 · rock 7.5 · rnb 6.5 · pop 3.5 · hiphop 0.0
4: 62.5
```||

━━━━━━━━ REPLY 8 ━━━━━━━━
### 🔑 Answers
||```python
no_device_count = plays.where(F.col("device").isNull()).count()

not_phone = (plays.where(~F.col("device").eqNullSafe("phone"))
                  .select("play_id"))       # ~ means NOT

genre_minutes = (plays
    .withColumn("genre", F.coalesce("genre", F.lit("unknown")))
    .groupBy("genre")
    .agg(F.coalesce(F.sum("minutes"), F.lit(0.0)).alias("total_minutes"))
    .orderBy(F.col("total_minutes").desc()))

pct_with_genre = plays.agg(
    F.round(F.count("genre") / F.count("*") * 100, 1)).first()[0]
```||

### 🌶️ Bonus: reply with your answer
Why is replacing a missing **genre** with `"unknown"` fine, but replacing missing **minutes** with `0` before an *average* is a bad idea?
||A label doesn't change any math. A fake 0 counts as a real zero-minute play and drags the average down. For a **sum**, 0 is harmless, which is why question 3 was safe.||

**Ready for more?** The intermediate lesson on pipeline expectations builds right on this: rules that never return NULL 🛡️

📚 **Go deeper:** Data Engineer Roadmap → Module 3, *Cleaning step by step* · prep.sheshipsdata.com
