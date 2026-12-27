━━━━━━━━ FORUM POST SETUP (not a message) ━━━━━━━━
Channel: #code-practice (forum)
Title: 📂 Reading files with messy names
Tags: Beginner, PySpark
Attach to the first message: messy-file-names-practice.ipynb
Then paste each REPLY below as its own message in the post, in order.

━━━━━━━━ FIRST MESSAGE (the post body) ━━━━━━━━
## 📂 Code practice: reading files with messy names
**Your code can skip a file without telling anyone. Here's how to stop it.**

**The problem:** files from vendors, exports and downloads are never tidy. `jobs.JSONL` instead of `jobs.jsonl`. A capital letter. A half-finished upload. A `(1)` copy from downloading twice. Code that matches file names exactly will **skip** some of them with no error, and you only find out when a dashboard has a hole in it.

**You'll learn to:**
• find every file, even with messy upper/lower case
• pull the date out of a file name with a regex
• skip junk files **with a reason**, never silently
• write clean file names for whoever comes next

📓 **Grab the notebook:** `messy-file-names-practice.ipynb` (attached). Works in any notebook with PySpark 3.5+ (Databricks, Fabric, Glue, EMR, Jupyter, Colab…). A small table near the top says which folder to use on your platform.

⏱️ ~10 min. Basic Python is enough. Follow along in the post 🧵

━━━━━━━━ REPLY 1 ━━━━━━━━
### 1️⃣ The idea in plain terms
A file name is **just text**, and code matches text **exactly**. On Linux, where nearly every data platform runs, and in cloud storage, `jobs.jsonl` and `jobs.JSONL` are **two different names**.

The mess is normal. The danger is code that **skips a file quietly**.

**The safe pattern:**
1️⃣ **List everything** in the folder
2️⃣ **Match a cleaned-up copy** of each name (ignore upper/lower case), but **keep the real name** for reading
3️⃣ **Report every file you skip, with the reason**
4️⃣ **When you write files, use one clean convention** so the next person doesn't need any of this

━━━━━━━━ REPLY 2 ━━━━━━━━
### 2️⃣ Worked example: a vendor's folder
```
'.DS_Store'
'Jobs_2026-12-04.jsonl'
'README.txt'
'jobs_2026-12-01.jsonl'
'jobs_2026-12-02.JSONL'
'jobs_2026-12-03.jsonl'
'jobs_2026-12-05.jsonl.tmp'
```
The "obvious" code:
```python
glob.glob(f"{LANDING}/jobs_*.jsonl")
```
```
glob found: ['jobs_2026-12-01.jsonl', 'jobs_2026-12-03.jsonl']
2 of 7 files, and no error
```
😬 `jobs_2026-12-02.JSONL` (upper-case extension) and `Jobs_2026-12-04.jsonl` (capital J) are real data, and they were **skipped without a word**.

━━━━━━━━ REPLY 3 ━━━━━━━━
### Match a cleaned copy, keep the real name
A **regex** (regular expression) describes the *shape* of a name:
```python
JOBS_FILE = re.compile(r"^jobs_(\d{4}-\d{2}-\d{2})\.jsonl$", re.IGNORECASE)
```
`^` start · `jobs_` · a date like `2026-12-01` · `.jsonl` · `$` end
The `( )` **captures** the date. `re.IGNORECASE` makes case not matter.

```python
for name in sorted(os.listdir(LANDING)):
    m = JOBS_FILE.match(name)
    if m:
        keep.append((name, m.group(1)))   # REAL name + date
    elif name.lower().endswith((".tmp", ".part")):
        skipped[name] = "still uploading: try again next run"
    else:
        skipped[name] = "unexpected name"
```
```
keep    2026-12-01 jobs_2026-12-01.jsonl
keep    2026-12-02 jobs_2026-12-02.JSONL
keep    2026-12-03 jobs_2026-12-03.jsonl
keep    2026-12-04 Jobs_2026-12-04.jsonl
skipped '.DS_Store' → unexpected name
skipped 'README.txt' → unexpected name
skipped 'jobs_2026-12-05.jsonl.tmp' → still uploading
```
We never **changed** a name. We only compared without caring about case.

━━━━━━━━ REPLY 4 ━━━━━━━━
### Read them, and remember where each row came from
`spark.read` takes a **list** of paths. `_metadata.file_name` is a hidden column with each row's file. `regexp_extract` pulls the date out of it:
```python
jobs = (spark.read.json([f"{LANDING}/{n}" for n, _ in keep])
  .withColumn("_source_file", F.col("_metadata.file_name"))
  .withColumn("file_date", F.to_date(
      F.regexp_extract("_source_file", r"(\d{4}-\d{2}-\d{2})", 1))))
```
```
_source_file           file_date   count
jobs_2026-12-01.jsonl  2026-12-01  2
jobs_2026-12-02.JSONL  2026-12-02  3
jobs_2026-12-03.jsonl  2026-12-03  2
Jobs_2026-12-04.jsonl  2026-12-04  1
```
All 8 rows. `_source_file` keeps the **real** name, which is what you record as "already loaded" so the file isn't loaded twice.

━━━━━━━━ REPLY 5 ━━━━━━━━
### Writing: give the next reader clean names
You can't fix the vendor, but **you** can be tidy. Copy each kept file into `standard/` with one convention (lower case, ISO date, `.jsonl`), and keep a **manifest** mapping old name → clean name:
```python
for name, day in keep:
    clean = f"jobs_{day}.jsonl"
    shutil.copyfile(f"{LANDING}/{name}", f"{STANDARD}/{clean}")
    manifest_rows.append((name, clean, day))
```
```
original_name          standard_name          file_date
jobs_2026-12-02.JSONL  jobs_2026-12-02.jsonl  2026-12-02
Jobs_2026-12-04.jsonl  jobs_2026-12-04.jsonl  2026-12-04
...
```
Why **copy** and not rename? The original is your evidence of what the vendor actually sent.

━━━━━━━━ REPLY 6 ━━━━━━━━
### 3️⃣ Your turn: a music app's download folder 🎧
Someone downloads a daily plays export by hand:
```
'PLAYS_2026-11-02.CSV'
'notes.txt'
'plays-2026-11-03.csv'
'plays_2026-11-01.csv'
'plays_2026-11-04 (1).csv'
'plays_2026-11-04.csv'
'plays_2026-11-05.csv.crdownload'
'plays_2026-11-07.csv'
'~$plays_2026-11-06.csv'
```
**Rules:** a plays file is `plays_YYYY-MM-DD.csv` **or** `plays-YYYY-MM-DD.csv`, any case. Skip everything else, checking **in this order**:
1. ends in `.crdownload`, `.part` or `.tmp` → `"still downloading"`
2. starts with `~$` → `"lock file"`
3. has `(1)`, `(2)`… → `"duplicate download"`
4. anything else → `"unexpected name"`

**Write:**
1. `keep` (real name + date, in date order) and `skipped` (name → reason)
2. `plays`: the kept files read with Spark, plus `_source_file` and `file_date`
3. clean copies in `clean/` + a `manifest`

Replace every `TODO`, run the ✅ check. Post a ✅ when you pass!

━━━━━━━━ REPLY 7 ━━━━━━━━
### 💡 Hints
||1. `[_-]` in a regex means "an underscore or a hyphen". `\d{4}` = exactly 4 digits.||
||2. Check the regex first. Only names that *don't* match go through the skip rules.||
||3. `re.search(r"\(\d+\)", name)` finds `(1)`. Brackets need a `\` in a regex.||
||4. Part 2 = the worked example's read, plus `.option("header", True)` (these are CSVs).||

### 🎯 Expected
||```
keep: 2026-11-01, 11-02 (PLAYS_…CSV), 11-03 (plays-…), 11-04, 11-07
skipped: notes.txt → unexpected name
         (1) copy → duplicate download
         .crdownload → still downloading
         ~$ file → lock file
plays: 9 rows from 5 files
```||

━━━━━━━━ REPLY 8 ━━━━━━━━
### 🔑 Answer (part 1)
||```python
PLAYS_FILE = re.compile(r"^plays[_-](\d{4}-\d{2}-\d{2})\.csv$", re.IGNORECASE)

for name in sorted(os.listdir(DOWNLOADS)):
    m = PLAYS_FILE.match(name)
    if m:
        keep.append((name, m.group(1)))
    elif name.lower().endswith((".crdownload", ".part", ".tmp")):
        skipped[name] = "still downloading"
    elif name.startswith("~$"):
        skipped[name] = "lock file"
    elif re.search(r"\(\d+\)", name):
        skipped[name] = "duplicate download"
    else:
        skipped[name] = "unexpected name"
```||
Parts 2 and 3 follow the worked example. Full answers are in `messy-file-names-solution.ipynb`.

### 🌶️ Bonus: reply with your answer
No Nov 5 or Nov 6 made it in. What do you tell the person who downloads these files?
||Nov 5 never finished downloading and Nov 6 is only an Excel lock file: download both days again. That's why skips need reasons: "missing data" becomes a to-do.||

🔎 **Want to see this go wrong in a real pipeline?** One of the bugs in the **Data Detective** case starts exactly like this.
