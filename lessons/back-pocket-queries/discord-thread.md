━━━━━━━━ FORUM POST SETUP (not a message) ━━━━━━━━
Channel: #code-practice (forum)
Title: 🧰 Back-pocket queries: 10 checks for when a number looks wrong
Tags: Beginner, SQL, Databricks
Attach to the first message: back-pocket-queries-practice.ipynb
Then paste each REPLY below as its own message in the post, in order.
Then pin the post: ⋯ on the post → Pin Post, so it stays at the top of #code-practice.

━━━━━━━━ FIRST MESSAGE (the post body) ━━━━━━━━
## 🧰 Back-pocket queries
**A number looks wrong. Don't stare at the dashboard: ask the data.** Keep this open at work. Every query only *reads*, so it's safe on any table.

`key` = the column that should be different on every row (`order_id` in an orders table).

**Is anything in here twice?**
1️⃣ `SELECT COUNT(*), COUNT(DISTINCT key) FROM t`
2️⃣ `SELECT key, COUNT(*) FROM t GROUP BY key HAVING COUNT(*) > 1`
3️⃣ `COUNT(*) OVER (PARTITION BY key)`, keep rows where it's `> 1`

**Did a join add or lose rows?**
4️⃣ `COUNT(*)` before vs after a `LEFT JOIN`
5️⃣ `t LEFT ANTI JOIN u ON t.key = u.key`

**Is anything missing or the wrong size?**
6️⃣ `COUNT(*) - COUNT(col)` for each column
7️⃣ `MIN(x), MEDIAN(x), MAX(x)` with `GROUP BY` a group that should look alike

**Is it up to date?**
8️⃣ `MAX(load_date)` with `GROUP BY source`

**What changed?**
9️⃣ `A EXCEPT B`, then `B EXCEPT A`

**The gotcha**
🔟 `least` / `greatest` go **across a row**; `MIN` / `MAX` go **down a column**

📓 **Practice notebook** attached: a plant shop with 10 hidden problems, one per query. Then your turn. In Databricks Free Edition: **Workspace → Import → File**, attach to serverless.

What each one means, with real output, in the replies 🧵

━━━━━━━━ REPLY 1 ━━━━━━━━
### 1️⃣–3️⃣ Is anything in here twice?
**1️⃣ Is there a duplicate at all?** `COUNT(*)` counts rows. `COUNT(DISTINCT order_id)` counts different orders. If every order is in once, they match. The gap = the number of extra copies.
```
row_count  order_count
15         14
```
One order is in here twice. Which one?

**2️⃣ Which key?** One group per `order_id`, count each, keep groups bigger than 1. `HAVING` is `WHERE` for after the counting.
```
order_id  copies
O1007     2
```
**3️⃣ Show me the whole rows.** `GROUP BY` squashes the copies into one line, so you can't compare them. `COUNT(*) OVER (PARTITION BY order_id)` counts the same way but **keeps every row**:
```sql
SELECT * FROM (
  SELECT *, COUNT(*) OVER (PARTITION BY order_id) AS copies
  FROM orders)
WHERE copies > 1
```
The two `O1007` rows are **identical**, down to `load_date`: a load that ran twice. Safe to drop one.

If the copies had **different** values, that's harder: two versions of the truth, and you need a rule for which one wins.

━━━━━━━━ REPLY 2 ━━━━━━━━
### 4️⃣–5️⃣ Did a join add or lose rows?
**4️⃣ Count before and after.** A join to a lookup table should add **columns, not rows**. Each order has one customer, so a `LEFT JOIN` should give back the same number of rows.
```
rows_before  rows_after
15           17
```
More rows = some order matched **two** customers and got copied. Run 2️⃣ on `customers`: `C04` is in there twice (Denver, then Dallas). She moved, and the table added a row instead of updating. Her sales now count double.

💡 Why `LEFT JOIN`? A plain `JOIN` can **add** rows (copies) and **drop** rows (no match) at the same time, and they can cancel out. A `LEFT JOIN` never drops rows, so any change means copies.

**5️⃣ Orphans.** An orphan points to something that isn't there: an order for a customer who doesn't exist. A plain join drops it **with no error**.
```sql
SELECT o.* FROM orders o
LEFT ANTI JOIN customers c ON o.customer_id = c.customer_id
```
`LEFT ANTI JOIN` = "keep the left rows with **no** match." It shows exactly what a join would throw away.
```
order_id  customer_id  amount
O1012     C09          41.0
```
Not on Spark? `LEFT JOIN ... WHERE c.customer_id IS NULL` does the same.

━━━━━━━━ REPLY 3 ━━━━━━━━
### 6️⃣–7️⃣ Is anything missing or the wrong size?
**6️⃣ NULLs per column.** `COUNT(col)` skips NULLs and `COUNT(*)` doesn't, so `COUNT(*) - COUNT(col)` = the NULLs in that column.
```
ship_date_nulls  delivered_date_nulls  amount_nulls
2                4                     2
```
Ask of every count: **is there a good reason for this to be blank?** Recent orders haven't shipped yet: fine. An order with no amount: not fine, and the sales total is too low.

PySpark does every column in one line:
```python
df.select([F.count(F.when(F.col(c).isNull(), 1)).alias(c) for c in df.columns])
```

**7️⃣ Does this number make sense?** Split into groups that **should look alike** and check the smallest, middle and biggest. The **median** is the middle value, so one huge order can't drag it around the way it drags an average.
```
channel    smallest  median  biggest
app        2900.0    3925.0  5100.0
web        29.5      38.0    52.0
wholesale  275.0     292.5   310.0
```
A normal web order is $38. A normal app order is $3,925?! A **100× gap** is the classic sign of **cents mixed with dollars**. Wholesale is bigger too, but that makes sense: bulk orders. The question is always *too big compared with what?*

━━━━━━━━ REPLY 4 ━━━━━━━━
### 8️⃣–9️⃣ Up to date? What changed?
**8️⃣ Freshness.** `MAX(load_date)` = the last time new data arrived. Ask it **per source**: if one source stops, the others keep the overall max looking fresh. (Today is Dec 14.)
```sql
SELECT channel, MAX(load_date) AS last_load,
       DATEDIFF(CURRENT_DATE(), MAX(load_date)) AS days_behind
FROM orders GROUP BY channel
```
```
channel    last_load   days_behind
wholesale  2026-12-09  5
app        2026-12-14  0
web        2026-12-14  0
```
Wholesale sales aren't down this week. Its **data is late**.

**9️⃣ What changed?** `A EXCEPT B` = rows in A that aren't exactly in B. Run it both ways:
• **today EXCEPT yesterday** → new rows + changed rows' **new** version
• **yesterday EXCEPT today** → deleted rows + changed rows' **old** version
```
today, not yesterday     yesterday, not today
O1006  46.0              O1002  24.0
O1014  2900.0            O1006  64.0
O1015  33.0
```
A key on **both** sides **changed** (`O1006`: $64 → $46). Only in today = **new**. Only in yesterday = **deleted** (`O1002`: orders shouldn't vanish!).

━━━━━━━━ REPLY 5 ━━━━━━━━
### 🔟 The gotcha: `least` / `greatest` vs `min` / `max`
• `MIN` / `MAX` go **down a column**: the smallest across many rows
• `least` / `greatest` go **across a row**: the smallest of a few columns in one row

So `least(order_date, ship_date, delivered_date)` = **the first thing that happened to this order**. Nothing happens before an order is placed:
```sql
SELECT order_id, order_date, ship_date
FROM orders
WHERE least(order_date, ship_date, delivered_date) < order_date
```
```
order_id  order_date  ship_date
O1009     2026-12-02  2026-11-02
```
Shipped a month before it was ordered. Someone typed 11 instead of 12.

⚠️ **NULL trap:** Spark, Databricks and Postgres **skip NULLs** in `least`/`greatest`. **Snowflake, BigQuery and MySQL** return NULL if any value is NULL, and those rows quietly drop out of your check. Wrap each column in `coalesce(...)` there.

**Ten problems in one small table, and not one threw an error.** That's why these live in your back pocket.

━━━━━━━━ REPLY 6 ━━━━━━━━
### 🚲 Your turn: bike share
Part 3 of the notebook. A ride report looks off. Write a SQL query for each:
1. **`q1`**: which `ride_id` is in `rides` more than once?
2. **`q2`**: `rides` row count before and after a `LEFT JOIN` to `members`
3. **`q3`**: rides whose member isn't in `members`
4. **`q4`**: median `minutes` per `bike_type`. Which type is in the wrong unit?
5. **`q5`**: last `load_date` per `station`. Which station is behind?
6. **`q6`**: rows in `rides_yesterday` that aren't exactly in `rides`

Run the ✅ check. Post a ✅ when you pass, and tell us what each finding means!

━━━━━━━━ REPLY 7 ━━━━━━━━
### 💡 Hints
||1. 2️⃣ with `rides` and `ride_id`.||
||2. Got 12 → 14? That's a plain `JOIN`. Use `LEFT JOIN`.||
||4. A ride of 840 minutes would be 14 hours. What unit is 60× too big?||
||6. Yesterday goes on the **left** of `EXCEPT`.||

### 🔑 Answers
||`R207` (in twice, with **different** minutes) · 12 → 15 (`M03` is in `members` twice) · `R209` (member `M99`) · ebike median is 840: **seconds**, not minutes · `Harbor` (last load Dec 9) · `R200` deleted, `R203` changed||

### 🌶️ Bonus: reply with your answer
Run `q2` with a plain `JOIN`: you get 14. Explain 12 → 14 using two things you found. Now imagine `M03` had only **one** ride. What would the count be, and why would it fool you?
||+1 copy for `M03`, −1 for the orphan `R209` = 12. A perfect-looking count hiding two problems. That's why 4️⃣ uses a `LEFT JOIN`.||

📚 **Go deeper:** *Data quality* (Module 8) in the Data Engineer Roadmap at prep.sheshipsdata.com
