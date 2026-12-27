━━━━━━━━ FORUM POST SETUP (not a message) ━━━━━━━━
Channel: #code-practice (forum)
Title: 🪟 Intermediate · Rebuild unique_roles() (window functions)
Tags: Intermediate, PySpark, SQL
Attach to the first message: lesson2-unique-roles-practice.ipynb
Then paste each REPLY below as its own message in the post, in order.

━━━━━━━━ FIRST MESSAGE (the post body) ━━━━━━━━
## 🧪 Code practice: rebuild `unique_roles()`
**Window functions: one winner per group + a summary of the whole group**

**The problem:** the same job shows up on the company's careers page, on Adzuna and on Google Jobs, each with a different id. In the DE Job Market Lakehouse, **355 postings are really 289 roles**. Count postings and you overcount the market. So which copy do you keep?

Our rule: **the employer's own posting wins over aggregators.** Today we take apart the 10-line function that does this, piece by piece, and then you rebuild it for a new problem.

**You'll learn:**
• `F.create_map` to turn a Python dict into a lookup column
• window **partition** vs **order**
• `row_number()` to pick a winner
• `collect_set` / `max` over a window for group-level columns, plus the sneaky bug that breaks them

📓 **Grab the notebook:** `lesson2-unique-roles-practice.ipynb` (attached). Works in any notebook with PySpark 3.5+ (Databricks, Fabric, Glue, EMR, Jupyter, Colab…).

⏱️ ~10 min. Follow along in the thread 🧵

━━━━━━━━ REPLY 1 ━━━━━━━━
### 1️⃣ The idea in plain terms
We need two things at once:
• **Pick a winner** in each group → one row survives
• **Summarize the whole group** onto that winner → "how many sites listed this role?"

A **window function** does both. It's like `GROUP BY`, except it **doesn't collapse the rows**: every row stays, and each row can "see" its whole group.

Here's the function we're taking apart:
```python
SOURCE_PRIORITY = {"greenhouse": 1, "lever": 1, "ashby": 1, "workday": 1,
                   "usajobs": 1, "serpapi": 2, "adzuna": 3}

def unique_roles(jobs):
    prio = F.create_map(*[x for k, v in SOURCE_PRIORITY.items()
                          for x in (F.lit(k), F.lit(v))])
    role = Window.partitionBy("dedupe_key")
    best = role.orderBy(F.coalesce(prio[F.col("source")], F.lit(9)),
                        F.col("last_seen").desc(), F.col("uid"))
    return (jobs
        .withColumn("listed_on_sources", F.size(F.collect_set("source").over(role)))
        .withColumn("announced", F.max(F.col("announced").cast("int")).over(role) == 1)
        .withColumn("_rn", F.row_number().over(best))
        .where("_rn = 1").drop("_rn"))
```

━━━━━━━━ REPLY 2 ━━━━━━━━
### 2️⃣ Worked example: Step 1, the priority map
Notebook Part 2: 8 postings, 3 real roles (`acme`, `bolt`, `cora`).

`F.create_map` wants a flat list: `key1, value1, key2, value2…`. The list comprehension just flattens the dict:
```
['greenhouse', 1, 'lever', 1, 'ashby', 1] ...
```
Then `prio[F.col("source")]` looks up each row's priority:
```
uid  source      raw_priority  priority
g-1  greenhouse  1             1
s-1  serpapi     2             2
a-1  adzuna      3             3
m-1  monster     NULL          9
```
`monster` isn't in the map → NULL. `coalesce(…, 9)` sends unknown sources to the **back of the line**.

SQL version: a `CASE`:
```sql
coalesce(CASE source WHEN 'greenhouse' THEN 1 ... WHEN 'serpapi' THEN 2
                     WHEN 'adzuna' THEN 3 END, 9)
```

━━━━━━━━ REPLY 3 ━━━━━━━━
### Step 2: Partition vs order
```python
role = Window.partitionBy("dedupe_key")
best = role.orderBy(F.coalesce(prio[F.col("source")], F.lit(9)),  # priority
                    F.col("last_seen").desc(), F.col("uid"))
```
• `partitionBy` = **who's in the group** (all postings of the same role)
• `orderBy` = **who goes first inside the group**

The sort has 3 parts: lowest priority → newest `last_seen` → `uid`. Why `uid`? If two rows tie on everything else, Spark could pick either one, and your table would change between runs. A final unique column makes it **deterministic** (same answer every run).

━━━━━━━━ REPLY 4 ━━━━━━━━
### Step 3: `row_number()` picks the winner
It numbers rows 1, 2, 3… inside each group, following the order:
```
uid  dedupe_key               source      last_seen   _rn
g-1  acme|data engineer       greenhouse  2026-12-05  1
s-1  acme|data engineer       serpapi     2026-12-06  2
a-1  acme|data engineer       adzuna      2026-12-07  3
s-3  bolt|analytics engineer  serpapi     2026-12-06  1
s-2  bolt|analytics engineer  serpapi     2026-12-04  2
a-2  bolt|analytics engineer  adzuna      2026-12-06  3
a-3  cora|platform engineer   adzuna      2026-12-01  1
m-1  cora|platform engineer   monster     2026-12-03  2
```
• **acme:** `g-1` wins even though Adzuna saw it more recently. Employer beats aggregator.
• **bolt:** no employer copy → SerpAPI (2) beats Adzuna (3), and the newer SerpAPI row wins.
• **cora:** unknown source got 9 → Adzuna wins.

SQL: `ROW_NUMBER() OVER (PARTITION BY dedupe_key ORDER BY priority, last_seen DESC, uid)`

━━━━━━━━ REPLY 5 ━━━━━━━━
### Step 4: Group-level columns
```python
.withColumn("listed_on_sources",
            F.size(F.collect_set("source").over(role)))
.withColumn("announced",
            F.max(F.col("announced").cast("int")).over(role) == 1)
```
• `collect_set` = the **distinct** values in the group → `F.size` counts them. acme → 3, bolt → 2 (two SerpAPI rows count once), cora → 2.
• `announced` should be true if **any** posting in the group says so. Cast true/false to 1/0, take the `max`, check `== 1`. That's "any", written as a max.

Every row gets the group's answer, so the winner carries it when the others are filtered out.

━━━━━━━━ REPLY 6 ━━━━━━━━
### ⚠️ Step 5: Why TWO windows?
Why not use `best` for everything? Try it:
```
uid  _rn  sources_RIGHT  sources_WRONG
g-1  1    3              1
s-1  2    3              2
a-1  3    3              3
s-3  1    2              1
s-2  2    2              1
a-2  3    2              2
a-3  1    2              1
m-1  2    2              2
```
Once a window has `orderBy`, Spark's default frame becomes **"from the first row up to this one"**, a running total. So every winner (`_rn = 1`) only sees **itself**.

Keep just the winners and every role looks like it's on one site. No error, just wrong numbers. 😬

👉 **Rule of thumb:** use an **unordered** window for whole-group summaries, and an **ordered** one only for `row_number()`. That's why `unique_roles()` has `role` *and* `best`.

━━━━━━━━ REPLY 7 ━━━━━━━━
### All together
```
uid  dedupe_key               source      announced  listed_on_sources
g-1  acme|data engineer       greenhouse  true       3
s-3  bolt|analytics engineer  serpapi     false      2
a-3  cora|platform engineer   adzuna      true       2
8 postings → 3 roles
```
Notice `g-1` says `announced = true` even though its own row was false. Adzuna's copy said true, and the group answer rode along. On the real data, this exact function takes **355 → 289**.

The notebook also has the full **SQL version** (a `WITH ranked AS (…)` + `WHERE rn = 1`). Run it and compare. Same 3 rows.

━━━━━━━━ REPLY 8 ━━━━━━━━
### 3️⃣ Your turn: company profiles 🏢
You're building a company directory. The same company shows up from its **own website**, **LinkedIn** and **Crunchbase** (sometimes a site you don't track). Notebook **Part 3** has `profiles`: 9 rows, 4 companies.

Write `best_profiles(profiles)` → **one row per `company_key`**:
1. Keep the best record: `website` (1) > `linkedin` (2) > `crunchbase` (3), anything else = 9. Ties → newest `updated_on` → smallest `profile_id`
2. `listed_on_sources`: how many **different** sources list the company
3. `is_hiring`: true if **any** source says hiring

Replace every `TODO`, then run the ✅ **check** cell. It compares your output to the expected answer: **9 profiles → 4 companies**.

Post a ✅ when you pass! Hints and answer below ⬇️

━━━━━━━━ REPLY 9 ━━━━━━━━
### 💡 Hints (one at a time)
||1. `prio` is the exact same line as the worked example. Only the dict changed.||
||2. Two windows: build the ordered one *from* the unordered one: `company.orderBy(...)`||
||3. "Any source says true" = `max` of the 0/1 version, `== 1`||
||4. Getting `listed_on_sources = 1` for everyone? Re-read the "Why TWO windows?" message 👀||

### 🎯 Expected output
||```
profile_id  company_key  source      listed_on_sources  is_hiring
p1          northwind    website     3                  true
p4          contoso      linkedin    2                  false
p8          fabrikam     crunchbase  2                  true
p9          tailspin     crunchbase  1                  false
```||

### 🔑 Answer
||```python
def best_profiles(profiles):
    prio = F.create_map(*[x for k, v in SOURCE_PRIORITY.items()
                          for x in (F.lit(k), F.lit(v))])
    company = Window.partitionBy("company_key")
    best = company.orderBy(F.coalesce(prio[F.col("source")], F.lit(9)),
                           F.col("updated_on").desc(), F.col("profile_id"))
    return (profiles
        .withColumn("listed_on_sources", F.size(F.collect_set("source").over(company)))
        .withColumn("is_hiring", F.max(F.col("is_hiring").cast("int")).over(company) == 1)
        .withColumn("_rn", F.row_number().over(best))
        .where("_rn = 1").drop("_rn"))
```||

━━━━━━━━ REPLY 10 ━━━━━━━━
### 🌶️ Bonus: reply with your answers
1. Why does Contoso's winner come from LinkedIn, not Crunchbase, even though Crunchbase is newer?
2. Both Contoso LinkedIn rows have the same `updated_on`. Which wins, and what decided it?
3. Change `SOURCE_PRIORITY` so Crunchbase beats LinkedIn. **Predict** which winners change, *then* run it.

||1. Priority is sorted **first**: LinkedIn (2) beats Crunchbase (3) before dates are even looked at. 2. `p4`: the tie falls through to `profile_id`, and `"p4" < "p5"`. 3. Only Contoso flips to `p6`. Northwind still has its website, and Fabrikam and Tailspin already had Crunchbase winners.||

📚 **Go deeper:** Data Engineer Roadmap → Module 9, *Window functions in depth* · prep.sheshipsdata.com
