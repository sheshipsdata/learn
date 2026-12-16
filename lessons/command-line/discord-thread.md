━━━━━━━━ FORUM POST SETUP (not a message) ━━━━━━━━
Channel: #code-practice (forum)
Title: 💻 The command line for data engineers
Tags: Beginner, Terminal
No attachment: the lesson lives in the repo (link in the first message).
Then paste each REPLY below as its own message in the post, in order.

━━━━━━━━ FIRST MESSAGE (the post body) ━━━━━━━━
## 💻 Code practice: the command line for data engineers
**Before data is a table, it's a file. Check the file first.**

A ticket vendor dropped a week of files in your landing folder. Some are fine. Some are empty, cut off, glued together, or saved on Windows. You'll find every problem **without opening a single file**, using the terminal.

**You'll learn to:**
• move around folders, and create, write and edit files (`>`, `>>`, `nano`)
• take a first look at any file (`head`, `tail`, `wc -l`)
• find problems with pipes (`grep`, `cut`, `sort | uniq`, `awk`)
• call an API and read the JSON (`curl`, `jq`)
• save your work to your own GitHub repo (`git add`, `commit`, `push`)

**Start here (free, nothing to install):**
1️⃣ On GitHub: **+ → New repository**, name it `de-practice`, tick **Add a README file**
2️⃣ On your repo: **Code → Codespaces → Create codespace on main**
3️⃣ In the terminal at the bottom:
```
git clone https://github.com/sheshipsdata/learn ~/learn
cp -r ~/learn/lessons/command-line .
cd command-line
```
4️⃣ Open `README.md` and follow along. `check.sh` tells you when you've got it. At the end you'll push your work to **your own repo**.

📖 Lesson: https://github.com/sheshipsdata/learn/tree/main/lessons/command-line

⏱️ ~40 min. No experience needed. Follow along in the post 🧵

━━━━━━━━ REPLY 1 ━━━━━━━━
### 1️⃣ Get around, and make a file
The terminal is always **in** one folder:
• `pwd` → where am I?
• `ls` → what's here?
• `cd folder` → go in · `cd ..` → go up one

💡 **Tab** finishes file names for you. **↑** brings back your last command.

**A CSV is just text.** Make one:
```bash
echo "id,name" > people.csv
echo "1,Ada" >> people.csv
echo "2,Grace" >> people.csv
cat people.csv
```
• `>` writes into a file (and creates it)
• `>>` **adds** to the end
⚠️ `>` **replaces everything**. Use `>` on the header line, then `>>`. **One arrow writes over, two arrows add on.**

**Edit it:** `nano people.csv` opens an editor right in the terminal. Arrow keys to move, type `3,Katherine` on a new line, **Ctrl+O** Enter to save, **Ctrl+X** to exit.

Why `nano`? On a server at work there's no mouse and no editor window. nano is almost always there.

`cp` copy · `mv` rename · `rm` delete (⚠️ no trash can!)

━━━━━━━━ REPLY 2 ━━━━━━━━
### 2️⃣ A first look at a file
**Never open a file you haven't sized up.** It could be 10 rows or 10 million.
```bash
ls -lh                              # sizes: spot the 0-byte file
head -n 3 tickets_2026-12-01.csv    # first 3 lines
tail -n 3 tickets_2026-12-01.csv    # last 3 (a cut-off upload shows here)
wc -l tickets_2026-12-01.csv        # count lines
```
```
21 tickets_2026-12-01.csv
```
21 lines, but **one is the header**. Skip it:
```bash
tail -n +2 tickets_2026-12-01.csv | wc -l
```
```
20
```
### The pipe `|`
**"Take what the first command prints and feed it into the next."**
`tail -n +2 file | wc -l` = *print from line 2 on, then count those lines.*

Each command does one small job. The pipe chains them into an assembly line. Everything next is a pipe.

━━━━━━━━ REPLY 3 ━━━━━━━━
### 3️⃣ Find things: `grep`, `cut`, `sort | uniq`
**`grep`** prints lines that contain some text. `-c` counts them, `-n` shows line numbers.
```bash
grep -c '^ticket_id' *.csv
```
`*` = every file. `^` = at the **start** of a line. So this counts header lines per file. It should be 1 each. A 2 means two files got glued together.

**`cut`** keeps one column: `-d,` splits at commas, `-f2` keeps field 2.

**`sort | uniq -c`** counts each value. `uniq` only compares a line with the one right above it, so **sort first** to put copies side by side.
```bash
tail -n +2 tickets_2026-12-01.csv | cut -d, -f2 | sort | uniq -c
```
```
      3 E101
      3 E102
      4 E103
      5 E104
      4 E105
      1 E106
```
That's `SELECT event_id, COUNT(*) ... GROUP BY event_id`, in one line.
`uniq -d` prints only the values that show up **more than once**: a duplicate finder.

━━━━━━━━ REPLY 4 ━━━━━━━━
### 4️⃣ Shape, hidden characters, zipped files
**Same number of columns on every row?** `awk -F,` splits each line at commas. `NF` = **n**umber of **f**ields.
```bash
awk -F, '{print NF}' tickets_2026-12-01.csv | sort | uniq -c
```
```
     21 6
```
One line of output = healthy. Show just the odd rows: `awk -F, 'NF != 6' file`
(A comma **inside** a value, like `Hall, East Wing`, pushes everything over by one column.)

**Invisible characters:** `cat -A` shows them all. A normal line ends in `$`. A **Windows** line ends in `^M$`, and that extra character can end up glued to your last column.
```bash
head -n 2 tickets_2026-12-01.csv | cat -A
```
```
ticket_id,event_id,venue,section,price,sold_at$
```
**Compressed `.gz` files:** `zcat` reads them without unzipping, so you can pipe them like anything else:
```bash
zcat tickets_2026-12-08.csv.gz | head -n 3
```

━━━━━━━━ REPLY 5 ━━━━━━━━
### 5️⃣ Call an API: `curl` + `jq`
An **API** is a web address that sends back data (usually JSON) instead of a page. `curl` fetches it. `-s` = silent. Save it with `>`, the same as before:
```bash
curl -s https://raw.githubusercontent.com/sheshipsdata/learn/main/lessons/command-line/api/events.json > events.json
```
**`jq`** reads JSON:
• `jq 'length' events.json` → how many items? `6`
• `jq '.[0]' events.json` → the first one (counting starts at 0)
• `jq -r '.[] | .artist' events.json` → every artist, one per line
• `jq '.[] | select(.capacity > 1000)' events.json` → only the matches, like `WHERE`

```json
{
  "event_id": "E101",
  "artist": "Nova Reign",
  "venue": "Riverside Hall",
  ...
}
```
A field that's **missing** comes back as `null`. Keep that in mind for the last question 👀

━━━━━━━━ REPLY 6 ━━━━━━━━
### 🎟️ Your turn: what's wrong with the delivery?
```bash
cp answers-template.txt answers.txt
cd landing
nano ../answers.txt
```
Find each one and type it after the `=`:
1. `empty_file`: which file has nothing in it?
2. `unfinished_file`: which file is still uploading?
3. `rows_dec05`: data rows in the Dec 5 file
4. `missing_price_dec01`: rows with no price in the Dec 1 file
5. `repeated_header_file`: which file has the header twice?
6. `duplicate_ticket`: which ticket is in the Dec 3 file twice?
7. `extra_comma_ticket`: which ticket's row has too many columns?
8. `windows_file`: which file was saved on Windows?
9. `gz_rows`: data rows in the `.gz` file. Does it match `manifest.txt`?
10. `no_venue_event`: which event has no venue in the API?

Save (Ctrl+O, Enter, Ctrl+X), then run:
```bash
bash ../check.sh
```
**Then save it to your repo.** Your codespace isn't forever; GitHub is:
```bash
cd /workspaces/de-practice
git add command-line
git commit -m "Command-line lesson: found 10 problems"
git push
```
add = pick the files · commit = save them with a label · push = send to GitHub.

Post a ✅ (and your repo link, if it's public) when you see 🎉!

━━━━━━━━ REPLY 7 ━━━━━━━━
### 💡 Hints
||1. `ls -lh`: look at the size column.||
||4. An empty column looks like `,,`||
||6. `cut -d, -f1 file | sort | uniq -d`||
||8. `head -n 2` each file into `cat -A`. Look for `^M$`.||
||9. `zcat file.gz | tail -n +2 | wc -l`||

### 🔑 Answers
||`tickets_2026-12-06.csv` (0 bytes) · `tickets_2026-12-07.csv.tmp` · 17 · 2 · `tickets_2026-12-02.csv` · `T3046` · `T3075` · `tickets_2026-12-05.csv` · 24 (the manifest says 25!) · `E105`||

### 🌶️ Bonus: reply with your answer
The manifest says the Dec 3 file has 19 rows, and it does. Why is that still **not** good news?
||One of those 19 is `T3046` sold twice. The count matches because the vendor counted the duplicate too. A matching count doesn't mean clean data.||

**Same checks, after the data is loaded:** the 🧰 Back-pocket queries post
📚 **Go deeper:** *Version control, environments and CI/CD* (Module 5) in the Data Engineer Roadmap at prep.sheshipsdata.com
