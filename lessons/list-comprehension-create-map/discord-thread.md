━━━━━━━━ FORUM POST SETUP (not a message) ━━━━━━━━
Channel: #code-practice (forum)
Title: 🐍 List comprehensions + create_map
Tags: Beginner, PySpark
Attach to the first message: list-comprehension-create-map-practice.ipynb
Then paste each REPLY below as its own message in the post, in order (1, 1b, 2, …).

━━━━━━━━ FIRST MESSAGE (the post body) ━━━━━━━━
## 🐍 Code practice: list comprehensions + `create_map`
**Decoding the one-liner that looks like a riddle**

You'll see lines like this in real PySpark code:
```python
prio = F.create_map(*[x for k, v in SOURCE_PRIORITY.items() for x in (F.lit(k), F.lit(v))])
```
It's not magic. It's **three small Python ideas stacked together**, plus one Spark function. By the end of this post you'll read it, write it, and know when to use it.

**You'll learn:**
• list comprehensions (with filters)
• two `for`s in one comprehension
• what `*` does in a function call
• `F.create_map`: a dict as a lookup column

📓 **Grab the notebook:** `list-comprehension-create-map-practice.ipynb` (attached). Works in any notebook with PySpark 3.5+ (Databricks, Fabric, Glue, EMR, Jupyter, Colab…).

⏱️ ~10 min. Basic Python is enough. 🧵

━━━━━━━━ REPLY 1 ━━━━━━━━
### 1️⃣ A list comprehension is a short `for` loop
```python
# the long way
names = []
for source in SOURCE_PRIORITY:
    names.append(source.upper())

# the comprehension
[source.upper() for source in SOURCE_PRIORITY]
```
Read it as: **[what to keep  for each item  in something]**

Add a filter with `if` at the end:
```python
[source for source, rank in SOURCE_PRIORITY.items() if rank == 1]
# ['greenhouse', 'lever']
```
`.items()` gives `(key, value)` pairs, and `source, rank` unpacks each pair into two names.

━━━━━━━━ REPLY 1b ━━━━━━━━
### 🧠 How to remember the order
The result comes **first**, even though it's computed last. Three tricks:

**1. Read it like SQL**
```
SELECT title      FROM tracks                   WHERE minutes > 3
[      title  for title, minutes in tracks  if  minutes > 3     ]
```
Keep → `for … in` → `if`. Same order you already know.

**2. Say it out loud:** "Give me **title**, for each **title, minutes** in **tracks**, if **minutes > 3**."

**3. Start from the loop.** The `for` and `if` stay in order (top to bottom → left to right). Only what's in `.append()` jumps to the front.

⚠️ **Two `if`s:** `if` alone goes at the **end** (drops items). `if … else …` goes at the **front** (keeps every item):
```python
[r for r in ranks if r == 1]                   # filter
["top" if r == 1 else "other" for r in ranks]  # choice
```
`[r for r in ranks if r == 1 else 0]` is a SyntaxError.

━━━━━━━━ REPLY 2 ━━━━━━━━
### 2️⃣ Two `for`s = a loop inside a loop
`create_map` wants one **flat** list: `key1, value1, key2, value2…`
```python
SOURCE_PRIORITY = {"greenhouse": 1, "lever": 1, "serpapi": 2, "adzuna": 3}

flat = []
for k, v in SOURCE_PRIORITY.items():   # outer: each pair
    for x in (k, v):                   # inner: key, then value
        flat.append(x)

# same thing, one line, same order
[x for k, v in SOURCE_PRIORITY.items() for x in (k, v)]
```
```
['greenhouse', 1, 'lever', 1, 'serpapi', 2, 'adzuna', 3]
```
💡 **Trick:** the `for`s go in the same order you'd indent them: outer first, inner second. Flip them and you get a `NameError` (or a wrong answer).

━━━━━━━━ REPLY 3 ━━━━━━━━
### 3️⃣ `*` unpacks a list into arguments
```python
def show(*args):
    return f"{len(args)} arguments: {args}"

pairs = ["greenhouse", 1, "lever", 1]
show(pairs)    # 1 arguments: (['greenhouse', 1, 'lever', 1],)
show(*pairs)   # 4 arguments: ('greenhouse', 1, 'lever', 1)
```
`create_map` takes keys and values as **separate arguments**, not one list. The `*` does that split.

━━━━━━━━ REPLY 4 ━━━━━━━━
### 4️⃣ `create_map`: a dict as a lookup column
`F.lit(x)` turns a plain Python value into a Spark column. Put it all together:
```python
prio = F.create_map(*[x for k, v in SOURCE_PRIORITY.items()
                      for x in (F.lit(k), F.lit(v))])

postings.withColumn("priority",
    F.coalesce(prio[F.col("source")], F.lit(9)))
```
```
uid  source      raw_priority  priority
g-1  greenhouse  1             1
a-1  adzuna      3             3
s-1  serpapi     2             2
m-1  monster     NULL          9
```
`monster` isn't in the dict → NULL → `coalesce` gives it a default.

**SQL:** `coalesce(map('greenhouse', 1, 'lever', 1, ...)[source], 9)`

━━━━━━━━ REPLY 5 ━━━━━━━━
### When to use which
🗺️ **`create_map` from a dict**: a small, fixed set of rules that lives in your code (priorities, labels)
🔀 **`CASE WHEN`**: 2–3 values, or rules with ranges (`pay > 200000`)
🔗 **a join to a lookup table**: rules that change often, or more than a few dozen values

━━━━━━━━ REPLY 6 ━━━━━━━━
### 5️⃣ Your turn: music plays 🎧
```python
tracks = [("Midnight Ledger", 3.5), ("Late Merge", 2.75), ("Null Island", 4.0),
          ("Lazy Eval", 2.5), ("Schema Drift", 6.5)]
DEVICE_GROUP = {"phone": "mobile", "tablet": "mobile",
                "laptop": "computer", "speaker": "home"}
```
1. **`long_tracks`**: titles of tracks longer than 3 minutes (one comprehension)
2. **`flat`**: `DEVICE_GROUP` flattened to `["phone", "mobile", "tablet", ...]`
3. **`grouped`**: `plays` + a `device_group` column from a `create_map`. Devices not in the dict → `"other"`
4. **`by_group`**: plays per `device_group`

Replace every `TODO`, run the ✅ check. Post a ✅ when you pass!

━━━━━━━━ REPLY 7 ━━━━━━━━
### 💡 Hints
||1. `[title for title, minutes in tracks if ...]`||
||2. Copy the two-`for` comprehension and swap in `DEVICE_GROUP`.||
||3. Reuse `flat`: `F.create_map(*[F.lit(x) for x in flat])`||
||4. Getting NULL instead of `"other"`? Wrap the lookup in `F.coalesce(..., F.lit("other"))`.||

### 🔑 Answers
||```python
long_tracks = [title for title, minutes in tracks if minutes > 3]
flat = [x for k, v in DEVICE_GROUP.items() for x in (k, v)]
device_map = F.create_map(*[F.lit(x) for x in flat])
grouped = plays.withColumn("device_group",
    F.coalesce(device_map[F.col("device")], F.lit("other")))
by_group = grouped.groupBy("device_group").agg(F.count("*").alias("plays"))
```||
||Expected: mobile 3 · computer 2 · other 2 · home 1||

### 🌶️ Bonus: reply with your answer
Add `"smartwatch": "wearable"` to `DEVICE_GROUP` and rerun. What changes, and what code did you **not** have to touch?
||Only the dict changed: `p06` moves from `other` to `wearable`, and the map, lookup and counts all follow. That's why the rules live in one dict.||

**See it in action:** this exact pattern picks the winning job posting in the **Rebuild `unique_roles()`** lesson.
