━━━━━━━━ FORUM POST SETUP (not a message) ━━━━━━━━
Channel: #code-practice (forum)
Title: 🌱 Beginner 2 · Loading files (CSV, JSON, Parquet)
Tags: Beginner, PySpark
Attach to the first message: beginner2-loading-files-practice.ipynb
Then paste each REPLY below as its own message in the post, in order.

━━━━━━━━ FIRST MESSAGE (the post body) ━━━━━━━━
## 🌱 Beginner code practice 2: Loading files
**CSV, JSON, Parquet, and why Spark sometimes guesses your types wrong**

**The problem:** almost every pipeline starts with "read this file." It sounds trivial until one row says `120k` instead of `120000` and your whole pay column quietly turns into text, or your bad rows silently become NULL and nobody notices for a month.

**You'll learn to:**
• read CSV, JSON and Parquet files with Spark
• see what happens when you let Spark guess the types vs when you tell it
• use the **safe pattern**: load as text, convert with `try_cast`, catch every bad value
• know why Parquet saves you from all this

📓 **Grab the notebook:** `beginner2-loading-files-practice.ipynb` (attached). Works in any notebook with PySpark 3.5+ (Databricks, Fabric, Glue, EMR, Jupyter, Colab…). The first cells write the practice files for you; a small table says which folder to use on your platform.

⏱️ ~10 min. Finish Beginner 1 first if `.select()` and `.where()` are new to you. 🧵

━━━━━━━━ REPLY 1 ━━━━━━━━
### 1️⃣ The idea in plain terms
Loading a file means Spark has to answer two questions:
**1. What are the columns called?** Is the first line a header?
**2. What type is each column?** Number, date, text?

For question 2 you have three choices:
🎲 **Let Spark guess** (`inferSchema`). Risk: one weird value changes the whole column.
📝 **Tell Spark** (`.schema(...)`). Risk: values that don't fit become NULL, *quietly*.
🛡️ **Load as text, convert yourself** (`try_cast`). A bit more code, but **you see every bad value**.

**Formats:**
• **CSV**: plain text with commas. No types at all.
• **JSON**: `{"key": value}` records. Can be nested. Some types (number vs text).
• **Parquet**: a binary, column-by-column format built for analytics. **The types are saved inside the file.**

━━━━━━━━ REPLY 2 ━━━━━━━━
### 2️⃣ Worked example: a messy postings file
```
uid,company,title,pay_min,posted_on
g-101,Acme,Data Engineer,120000,2026-12-01
a-102,Bolt,Junior Data Engineer,120k,2026-12-02
l-103,Cora,Analytics Engineer,,2026-12-03
w-104,Dyno,Senior Data Engineer,160000,Dec 4 2026
s-105,Eon,"Data Engineer, Platform",95000,2026-12-05
```
Spot the problems: `120k`, an **empty** pay, `Dec 4 2026`. And the comma in `"Data Engineer, Platform"` is inside quotes, so it's one value (Spark handles that for you).

**Without `header`**, the first line becomes a data row and the columns are named `_c0, _c1…`:
```python
spark.read.option("header", True).csv(path)
```

━━━━━━━━ REPLY 3 ━━━━━━━━
### 🎲 Let Spark guess
```python
guessed = (spark.read.option("header", True)
                     .option("inferSchema", True).csv(path))
guessed.printSchema()
```
```
 |-- pay_min: string
 |-- posted_on: string
```
😬 **Both columns became text.** One `120k` and one `Dec 4 2026` were enough. Now `pay_min > 100000` compares text, not numbers, and you get nonsense with no error.

Guessing is fine for poking around. For a pipeline, you decide the types.

━━━━━━━━ REPLY 4 ━━━━━━━━
### 📝 Tell Spark, and choose what happens to bad rows
```python
schema = "uid string, company string, title string, pay_min int, posted_on date"
spark.read.option("header", True).option("mode", "PERMISSIVE").schema(schema).csv(path)
```
**PERMISSIVE** (default): bad values → NULL
```
a-102  Bolt  NULL    2026-12-02   ← was 120k
l-103  Cora  NULL    2026-12-03   ← really blank
w-104  Dyno  160000  NULL         ← was Dec 4 2026
```
**DROPMALFORMED**: `a-102` and `w-104` are dropped
**FAILFAST**: the whole read stops with an error

Problem with PERMISSIVE: `a-102` now looks **exactly like** `l-103`. You can't tell a typo from a real blank anymore. 🤔

(Sound familiar? It's the same idea as warn / drop / fail in pipeline expectations.)

━━━━━━━━ REPLY 5 ━━━━━━━━
### 🛡️ The safe pattern: load as text, convert yourself
```python
raw = spark.read.option("header", True).csv(path)   # all text, can't fail

typed = (raw
  .withColumn("pay_min_num", F.expr("try_cast(pay_min AS INT)"))
  .withColumn("posted_date", F.expr("try_cast(posted_on AS DATE)")))
```
`try_cast` returns **NULL** when a value doesn't fit. Why not plain `cast`? With ANSI mode on (the default in Spark 4 and most platforms today), `CAST('120k' AS INT)` **stops the job with an error**.

**A bad value = there was text, but the converted value is NULL:**
```python
bad_pay  = F.col("pay_min").isNotNull()   & F.col("pay_min_num").isNull()
bad_date = F.col("posted_on").isNotNull() & F.col("posted_date").isNull()

checked = typed.withColumn("problem", F.concat_ws(", ",
    F.when(bad_pay, "pay_min"), F.when(bad_date, "posted_on")))
```
```
a-102  120k        pay_min
w-104  Dec 4 2026  posted_on
```
`l-103` stays **good**: its pay was truly blank. `F.when(cond, value)` gives NULL when the condition is false, and `concat_ws` skips NULLs.

━━━━━━━━ REPLY 6 ━━━━━━━━
### 💾 Parquet keeps your types
```python
good.write.mode("overwrite").parquet(f"{BASE}/postings_parquet")
spark.read.parquet(f"{BASE}/postings_parquet").printSchema()
```
```
 |-- pay_min: integer
 |-- posted_on: date
```
No header, no schema, no options needed when reading it back. (Parquet saves a **folder** of files, not one file. In a lakehouse you'll usually save a **table format** like Delta Lake or Iceberg, which is Parquet plus a change log.)

**JSON** (quick look): `spark.read.json(path)` reads nested data as a `struct` (`pay.min`, `pay.max`) and lists as an `array`.

**Good to know:** many ingestion tools do a version of the safe pattern for you. Databricks Auto Loader, for example, puts values that don't fit the schema in a `_rescued_data` column instead of dropping them. Knowing the pattern yourself works on any platform.

━━━━━━━━ REPLY 7 ━━━━━━━━
### 3️⃣ Your turn: a music plays export 🎧
Notebook **Part 3** writes `plays.csv`. Some rows are broken.

1. **`raw`**: read it with a header, **everything as text**
2. **`typed`**: add `minutes_num` (minutes → **double**) and `played_date` (played_on → **date**), both with `try_cast`
3. **`bad_plays`**: rows where a value was there but didn't convert. Columns `play_id, problem` (`"minutes"`, `"played_on"` or `"minutes, played_on"`)
4. **`good_plays`**: every other row as `play_id, track, artist, minutes, played_on`, with real types. Save as Parquet, then read it back as **`reloaded`**

The ✅ check tests your bad rows, your good rows and the types after the reload. Post a ✅ when you pass!

━━━━━━━━ REPLY 8 ━━━━━━━━
### 💡 Hints
||1. Step 1 is one line: `spark.read.option("header", True).csv(plays_path)`||
||2. Steps 3–4 follow the 🛡️ safe-pattern message above almost line for line. Just swap the column names.||
||3. Is `p05` showing as bad? It has an empty `minutes`, which is NULL **before** converting too, so it's not a bad value. Use `isNotNull()` on the text column.||

### 🎯 Expected
||```
bad:  p02 minutes · p04 played_on · p08 minutes, played_on
good: p01 p03 p05 p06 p07
types after reload: minutes double, played_on date
```||

━━━━━━━━ REPLY 9 ━━━━━━━━
### 🔑 Answer
||```python
raw = spark.read.option("header", True).csv(plays_path)
typed = (raw
  .withColumn("minutes_num", F.expr("try_cast(minutes AS DOUBLE)"))
  .withColumn("played_date", F.expr("try_cast(played_on AS DATE)")))

bad_minutes = F.col("minutes").isNotNull() & F.col("minutes_num").isNull()
bad_date = F.col("played_on").isNotNull() & F.col("played_date").isNull()
checked = typed.withColumn("problem", F.concat_ws(", ",
    F.when(bad_minutes, "minutes"), F.when(bad_date, "played_on")))
bad_plays = checked.where("problem <> ''").select("play_id", "problem")

good_plays = (checked.where("problem = ''")
  .select("play_id", "track", "artist",
          F.col("minutes_num").alias("minutes"),
          F.col("played_date").alias("played_on")))
good_plays.write.mode("overwrite").parquet(f"{BASE}/good_plays")
reloaded = spark.read.parquet(f"{BASE}/good_plays")
```||

### 🌶️ Bonus
Can you **rescue** `p04`'s date (`12/02/2026`) instead of dropping it? ||`F.coalesce(F.expr("try_cast(played_on AS DATE)"), F.expr("to_date(try_to_timestamp(played_on, 'MM/dd/yyyy'))"))`: try the standard format, then the US one.||

**Next up:** Beginner 3, NULL 101 🕳️

📚 **Go deeper:** Data Engineer Roadmap → Module 2, *File formats* · prep.sheshipsdata.com
