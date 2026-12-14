━━━━━━━━ FORUM POST SETUP (not a message) ━━━━━━━━
Channel: #code-practice (forum)
Title: 🛡️ Intermediate · Pipeline expectations + quarantine
Tags: Intermediate, Databricks, PySpark, SQL
Attach to the first message: lesson1-expectations-practice.ipynb
Then paste each REPLY below as its own message in the post, in order.

━━━━━━━━ FIRST MESSAGE (the post body) ━━━━━━━━
## 🧪 Code practice: pipeline expectations
**warn vs drop vs fail, the NULL trap, and building a quarantine table**

**The problem:** bad rows either sneak into your tables and mess up every chart downstream, or they crash your pipeline at 2am. Expectations let you decide *ahead of time* which happens for each kind of bad row.

In the DE Job Market Lakehouse, we threw a "chaos file" of 7 deliberately broken rows at the pipeline. All 7 landed in a quarantine table, each labeled with the exact rule it broke. Today you'll learn how that works and build one yourself.

**You'll learn to:**
• choose between warn, drop and fail
• write rules that never return NULL (and see why that matters)
• build a quarantine table with a column naming the rules each row broke

📓 **Grab the notebook:** `lesson1-expectations-practice.ipynb` (attached). In Databricks Free Edition: **Workspace → Import → File**, then attach it to serverless compute.

⏱️ ~10 min. Basic SQL + Python is all you need. Follow along in the thread 🧵

━━━━━━━━ REPLY 1 ━━━━━━━━
### 1️⃣ The idea in plain terms

An **expectation** is a named rule that every row *should* pass. It's just a SQL condition that's true for a good row:
```python
"has_title": "title IS NOT NULL AND title <> ''"
```
Then you pick **what happens when a row breaks it**:

🟡 **warn**: row is **kept**, pipeline keeps going, the failure is counted
🟠 **drop**: row is **removed**, pipeline keeps going, the failure is counted
🔴 **fail**: the pipeline **stops**

**Quarantine** = a second table that catches the dropped rows, plus a `failed_rules` column saying why. Dropping without quarantine means bad rows disappear without a trace.

━━━━━━━━ REPLY 2 ━━━━━━━━
### How do you choose?
Ask three questions about a row that breaks the rule:

1. **Is it information, not an error?** → 🟡 warn
   _No pay listed. The posting is real; the missing pay is the interesting part._
2. **Would it mislead someone downstream?** → 🟠 drop
   _pay_min 200,000 > pay_max 90,000. That would wreck a "median pay" chart._
3. **Does it mean the whole batch is probably wrong?** → 🔴 fail
   _A source we've never heard of = a new scraper or a config typo. Stop and look._

💡 Real numbers from 355 postings: `pay_listed` (warn) failed **150** times, `fresh_posting` **81**, `posted_at_present` **71**. Those aren't bugs. They're **market insights**: 42% of postings hide pay. That's why they're warns, not drops.

━━━━━━━━ REPLY 3 ━━━━━━━━
### 2️⃣ Worked example: run Part 2 of the notebook

8 job postings, most broken on purpose. Step 1 runs each of the project's **drop rules** as its own true/false column. The `false` values:
```
a-103  title "   "            → has_title ❌
w-104  pay 200,000 / 90,000   → pay_range_valid ❌
g-105  pay_min -5,000         → pay_not_negative ❌
z-106  no company, posted
       3 days after first seen → has_company ❌ posted_not_future ❌
```
Wait, a title of only spaces fails `title <> ''`? Only because the notebook's `clean()` **trims spaces first**, so `"   "` becomes `""`. Cleaning before checking matters.

━━━━━━━━ REPLY 4 ━━━━━━━━
### ⚠️ The NULL trap (Step 2)
Why is the real pay rule so long? Try the obvious version:
```sql
pay_min <= pay_max
```
```
uid    pay_min pay_max naive_rule
l-102  NULL    NULL    NULL
w-104  200000  90000   false
s-107  130000  NULL    NULL
u-108  NULL    NULL    NULL
```
NULL compared to anything isn't true or false; it's **NULL** ("unknown"). And `WHERE` only keeps rows where the condition is **true**. `NOT NULL` is still NULL.

So filter kept rows with the rule and quarantine with `NOT rule`:
```
kept: 4   quarantined: 1   total rows: 8
rows in NEITHER table: 3
```
😱 3 perfectly good postings **vanished**. No error, no warning.

━━━━━━━━ REPLY 5 ━━━━━━━━
### The fix, in two layers

**Layer 1: write rules that always answer true or false.** Handle the "it's fine" NULL cases first, then the real test:
```sql
pay_min IS NULL OR pay_max IS NULL OR pay_min <= pay_max
```
Same idea for dates:
```sql
posted_at IS NULL OR first_seen IS NULL OR posted_at <= first_seen + INTERVAL 1 DAY
```

**Layer 2: the seatbelt.** Wrap every rule in `coalesce(rule, false)`. `coalesce` returns the first non-NULL value, so a NULL you missed counts as *broken* and shows up in quarantine where you can see it, instead of vanishing.

Result:
```
kept: 7   quarantined: 1   neither: 0
```

━━━━━━━━ REPLY 6 ━━━━━━━━
### 3️⃣ Quarantine from the same rules (Step 3)
One dict of rules feeds **both** tables, so they can never disagree. Python just writes the SQL:
```python
def quarantine_condition():
    # quarantined if ANY rule is not true
    return " OR ".join(
        f"NOT coalesce(({e}), false)" for e in DROP_RULES.values())

def failed_rules_sql():
    # rule name if broken, else NULL ...
    parts = ", ".join(
        f"CASE WHEN NOT coalesce(({e}), false) THEN '{n}' END"
        for n, e in DROP_RULES.items())
    # ... into an array, NULLs thrown out
    return f"filter(array({parts}), x -> x IS NOT NULL)"
```
`x -> x IS NOT NULL` is a **lambda**: a tiny unnamed function `filter` runs on each item.
```
a-103  [has_title]
w-104  [pay_range_valid]
g-105  [pay_not_negative]
z-106  [has_company, posted_not_future]
clean: 4 + quarantine: 4 = 8 rows. Nothing lost.
```

━━━━━━━━ REPLY 7 ━━━━━━━━
### Warn + fail, and the real pipeline
**Step 4:** warn rules just count. On the 4 clean rows: `pay_listed` 1, `fresh_posting` 1.
**Step 5:** add a posting from `monster` (not on our list):
```
❌ Pipeline stopped: 1 row(s) failed 'known_source'
```
**In the project** you don't write those loops. You hand the dicts to **decorators** (the `@` lines that add behavior to a function), and the pipeline does the keeping, dropping, stopping and counting:
```python
@dp.table(name=t("silver", "job_sightings"))
@dp.expect_all(WARN_RULES)          # keep + count
@dp.expect_all_or_drop(DROP_RULES)  # remove + count
@dp.expect_all_or_fail(FAIL_RULES)  # stop
def job_sightings():
    return clean(spark.readStream.table(t("bronze", "jobs_raw")))
```
The quarantine table is a second `@dp.table` using the same `quarantine_condition()`. (`@dp` only runs inside a Lakeflow pipeline, which is why the notebook uses plain Spark.)

━━━━━━━━ REPLY 8 ━━━━━━━━
### 4️⃣ Your turn: job application tracker 📋
You're tracking your own applications. Some rows were typed in a hurry. Notebook **Part 3** has the data (`apps`, 8 rows).

**Write three drop rules.** Each must return **true or false on every row, never NULL**:
1. `has_company`: company is present and not blank (one company is only spaces, and there's no `clean()` this time)
2. `interview_after_applied`: when both dates are known, the interview isn't before the application
3. `salary_positive`: when a salary ask is given, it's above 0

Then write `keep_condition`, `quarantine_condition` and `failed_rules_sql`. Replace every `TODO` and run the ✅ **check** cell. It tests:
• no rule ever returns NULL
• quarantine has the right rows **and** the right `failed_rules`
• the kept table has the right rows

Post a ✅ when you pass! Hints and answers below ⬇️

━━━━━━━━ REPLY 9 ━━━━━━━━
### 💡 Hints (one at a time)
||1. Start each rule with the "it's fine" cases: `X IS NULL OR ...`||
||2. `trim(company) <> ''` catches a company of only spaces||
||3. The three functions are almost word for word the ones in the quarantine message above. They just take `rules` as an argument.||

### 🎯 Expected quarantine
||```
a2  [has_company]
a4  [interview_after_applied]
a5  [salary_positive]
a6  [has_company, interview_after_applied]
kept: a1, a3, a7, a8
```||

### 🔑 Answer: the rules
||```python
RULES = {
  "has_company": "company IS NOT NULL AND trim(company) <> ''",
  "interview_after_applied": "applied_on IS NULL OR interview_on IS NULL OR interview_on >= applied_on",
  "salary_positive": "salary_ask IS NULL OR salary_ask > 0",
}
```||
The three functions are the ones from the quarantine message above, with `rules` passed in. Full answer is in `lesson1-expectations-solution.ipynb`.

━━━━━━━━ REPLY 10 ━━━━━━━━
### 🌶️ Bonus: warn, drop or fail? Reply with your pick + why
1. A batch arrives with `status = 'ghosted??'` (allowed: applied, interview, offer, rejected)
2. A row has no link to the job posting
3. `applied_on` is in the future

||**Suggested:** 1 → **fail**: an unknown status means the form or import changed; stop and look. 2 → **warn**: still a real application; the count tells you how often you forget the link. 3 → **drop**: it's a typo and would throw off "days since applied" charts. Reasonable people can differ. The *why* matters more than the pick.||

📚 **Go deeper:** Data Engineer Roadmap → Module 8, *Data quality* · prep.sheshipsdata.com
