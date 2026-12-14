━━━━━━━━ FORUM POST SETUP (not a message) ━━━━━━━━
Channel: #code-practice (forum)
Title: 🌱 Beginner 1 · Spark for SQL people
Tags: Beginner, PySpark, SQL
Attach to the first message: beginner1-spark-for-sql-people-practice.ipynb
Then paste each REPLY below as its own message in the post, in order.

━━━━━━━━ FIRST MESSAGE (the post body) ━━━━━━━━
## 🌱 Beginner code practice 1: Spark for SQL people
**If you can write SQL, you already know most of Spark.**

**The problem:** every data engineering job post says "Spark" or "PySpark," and it sounds like a whole new language. It mostly isn't. It's the same SELECT / WHERE / GROUP BY you know, written as Python methods, and it runs on data too big for one computer.

**You'll learn to:**
• read a Spark DataFrame like a table
• translate SELECT, WHERE, ORDER BY and GROUP BY into PySpark
• run the same query in SQL inside a notebook
• know what "lazy" means (it comes up in interviews)

📓 **Grab the notebook:** `beginner1-spark-for-sql-people-practice.ipynb` (attached). In Databricks Free Edition: **Workspace → Import → File**, then attach it to serverless compute.

⏱️ ~10 min. Basic SQL is all you need. Follow along in the thread 🧵

━━━━━━━━ REPLY 1 ━━━━━━━━
### 1️⃣ The idea in plain terms
• A **DataFrame** is a table: named columns, each with a type, and rows.
• **Spark** splits that table across many computers, so the same code works on 10 rows or 10 billion.
• You can talk to it two ways, on the same engine:
  **PySpark**: `.select()`, `.where()`, `.groupBy()`
  **SQL**: `spark.sql("SELECT ...")`

**Your cheat sheet:**
```
SELECT a, b          →  .select("a", "b")
x + y AS z           →  .withColumn("z", F.col("x") + F.col("y"))
WHERE ...            →  .where(...)
ORDER BY a DESC      →  .orderBy(F.col("a").desc())
GROUP BY a, COUNT(*) →  .groupBy("a").agg(F.count("*"))
LIMIT 3              →  .limit(3)
```
`F` is `pyspark.sql.functions`, Spark's toolbox of functions. `F.col("x")` means "the column called x".

━━━━━━━━ REPLY 2 ━━━━━━━━
### 2️⃣ Worked example: 10 job postings
Run the first cells. `printSchema()` is like `DESCRIBE` in SQL:
```
 |-- uid: string
 |-- company: string
 |-- level: string
 |-- pay_min: integer
 |-- pay_max: integer
 ...
```
**Make a new column and pick columns:**
```python
(postings
   .withColumn("pay_mid", (F.col("pay_min") + F.col("pay_max")) / 2)
   .select("uid", "title", "pay_min", "pay_max", "pay_mid")
   .show(3))
```
```sql
SELECT uid, title, pay_min, pay_max, (pay_min + pay_max) / 2 AS pay_mid
FROM postings LIMIT 3
```
Each method returns a **new** DataFrame, so you chain them top to bottom like a recipe.

━━━━━━━━ REPLY 3 ━━━━━━━━
### Filter: two styles, same result
```python
# PySpark style
postings.where((F.col("level") == "entry") & (F.col("state") == "VA"))

# SQL-string style
postings.where("level = 'entry' AND state = 'VA'")
```
```
l-102  Junior Data Engineer
g-105  Data Engineer I
s-108  Data Engineering Intern
```
⚠️ The #1 beginner error: in PySpark, **AND is `&`, OR is `|`**, and **each condition needs its own `( )`**. Python's `and` / `or` won't work here.

**Sort** (biggest first, `uid` to break ties):
```python
postings.orderBy(F.col("pay_max").desc(), "uid")
```

━━━━━━━━ REPLY 4 ━━━━━━━━
### Group and summarize
```python
(postings
   .withColumn("pay_mid", (F.col("pay_min") + F.col("pay_max")) / 2)
   .groupBy("level")
   .agg(F.count("*").alias("postings"),
        F.round(F.avg("pay_mid"), 0).alias("avg_pay_mid"))
   .orderBy(F.col("avg_pay_mid").desc()))
```
```
level   postings  avg_pay_mid
senior  2         192500.0
mid     5         125900.0
entry   3         76667.0
```
`.agg(...)` holds all your aggregates, and `.alias()` is `AS`.

**Same thing in SQL**: register a **temp view** (a table name that lives only in this session):
```python
postings.createOrReplaceTempView("postings")
spark.sql("""
  SELECT level, COUNT(*) AS postings,
         ROUND(AVG((pay_min + pay_max) / 2), 0) AS avg_pay_mid
  FROM postings GROUP BY level ORDER BY avg_pay_mid DESC
""")
```
The notebook checks that both answers are identical ✅

━━━━━━━━ REPLY 5 ━━━━━━━━
### 💤 Spark is lazy
```python
query = postings.where("state = 'DC'").select("uid", "title")
# returns instantly: nothing has run yet!
query.count()   # ← THIS runs it → 3
```
Writing a query only builds a **plan**. Spark waits until you ask for a result with an **action** (`show`, `count`, `collect`, saving a table) and then runs the whole plan at once. That lets it optimize, like skipping columns you never use.

💬 Interview question: *"What's the difference between a transformation and an action in Spark?"* Transformations (`select`, `where`, `groupBy`) build the plan. Actions run it. Now you know.

━━━━━━━━ REPLY 6 ━━━━━━━━
### 3️⃣ Your turn: music streaming plays 🎧
Notebook **Part 3** has `plays`: 10 plays with `play_id, track, artist, genre, minutes, device, played_on`.

**A. `long_phone_plays`**: plays on a `phone` lasting **more than 3 minutes**. Columns `play_id, track, minutes`, longest first.

**B. `top_artists`** (PySpark): per artist, `plays` (how many) and `total_minutes`. Sort by `total_minutes` biggest first, **ties → artist A to Z**, top 3. Columns: `artist, plays, total_minutes`.

**C. `top_artists_sql`**: same as B, in SQL. The temp view `plays` is already registered.

Replace every `TODO`, then run the ✅ **check** cell. Post a ✅ when you pass! Hints and answers below ⬇️

━━━━━━━━ REPLY 7 ━━━━━━━━
### 💡 Hints (one at a time)
||1. A is `where` → `select` → `orderBy`. Two conditions → `&`, each in `( )`.||
||2. B: `F.count("*")` and `F.sum("minutes")` inside one `.agg(...)`, each with `.alias(...)`.||
||3. B fails on row order? Two artists tie at 9.25. Add `"artist"` as a second sort column.||

### 🎯 Expected
||```
A: p08 6.5 · p06 5.25 · p10 4.25 · p04 4.0 · p01 3.5

B/C: artist           plays  total_minutes
     The Schemas      3      11.75
     Delta Lake Kids  2      9.25
     Nova Reign       3      9.25
```||

━━━━━━━━ REPLY 8 ━━━━━━━━
### 🔑 Answers
||```python
long_phone_plays = (plays
    .where((F.col("device") == "phone") & (F.col("minutes") > 3))
    .select("play_id", "track", "minutes")
    .orderBy(F.col("minutes").desc()))

top_artists = (plays.groupBy("artist")
    .agg(F.count("*").alias("plays"),
         F.sum("minutes").alias("total_minutes"))
    .orderBy(F.col("total_minutes").desc(), "artist")
    .limit(3))
```||
||```sql
SELECT artist, COUNT(*) AS plays, SUM(minutes) AS total_minutes
FROM plays
GROUP BY artist
ORDER BY total_minutes DESC, artist
LIMIT 3
```||
Full answers are in `beginner1-spark-for-sql-people-solution.ipynb`.

### 🌶️ Bonus: reply with your answer
Which genre has the most total minutes **on phones only**? ||hiphop: 4.0 + 5.25 = 9.25||

**Next up:** Beginner 2, loading files (and why Spark sometimes guesses your column types wrong) 📂

📚 **Go deeper:** Data Engineer Roadmap → Module 3, *SQL to PySpark and back* · prep.sheshipsdata.com
