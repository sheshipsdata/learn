# Back-pocket queries: 10 checks for when a number looks wrong
**Level:** Beginner · **Time:** ~20 minutes · **Runs on:** Databricks Free Edition (or any PySpark 3.5+)

A cheat sheet to keep open at work. When a dashboard number looks off, these 10 short, read-only queries tell you where to look: duplicates, joins that copy or drop rows, missing values, wrong units, stale sources, changed rows, and the `least`/`greatest` vs `min`/`max` gotcha.

| File | What it is |
|---|---|
| `back-pocket-queries-practice.ipynb` | the lesson: the idea, a worked example where each query finds one problem hidden in a plant shop's data, then your turn with a ✅ check cell |
| `back-pocket-queries-solution.ipynb` | the same notebook with every answer filled in. Try first! |
| `discord-thread.md` | the cheat sheet as pinned in the She Ships Data Discord, `#code-practice` |

## How to run it
1. In Databricks Free Edition: **Workspace → Import → File**, pick the practice notebook.
2. Attach it to **serverless** compute and run the cells top to bottom.
3. Replace every `TODO` in Part 3 with a SQL query, then run the ✅ check cell until it passes.

The last cell of the notebook has all 10 queries in SQL and PySpark side by side.
