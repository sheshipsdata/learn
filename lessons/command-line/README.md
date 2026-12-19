# The command line for data engineers
**Level:** Beginner · **Time:** ~40 minutes · **Runs in:** GitHub Codespaces (free, nothing to install)

Before data becomes a table, it's a **file**. Somebody has to check that file: is it all there, is it the right shape, is anything weird in it? The fastest way to check is the **terminal**, the text window where you type commands instead of clicking.

You'll use it to:
- move around folders and create, write and edit files
- take a first look at a file without opening it
- find the problems hiding in a vendor's delivery folder
- call an API and read the JSON it sends back
- save your work to your own GitHub repo with git

| File | What it is |
|---|---|
| `README.md` | this lesson |
| `landing/` | a ticket vendor's delivery folder, with problems hidden in it |
| `api/events.json` | the data behind the API you'll call in Part 4 |
| `answers-template.txt` | where you'll write what you find |
| `check.sh` | ✅ checks your answers |
| `discord-thread.md` | the lesson as posted in the She Ships Data Discord, `#code-practice` |

---

## Part 0: Your own repo and a terminal

### Make a repo of your own
A **repository** (repo) is a project folder that git keeps track of: every change, who made it and when. You'll make one now and save your work to it at the end of the lesson.

1. Sign in to GitHub (a free account is fine). Top right, click **+** → **New repository**.
2. Name it `de-practice`. Public or private, your choice.
3. Tick **Add a README file**, then click **Create repository**.

### Open a terminal on it: Codespaces
A **codespace** is a small Linux computer in the cloud that you use through your browser. Data pipelines mostly run on Linux, so this is the same kind of machine you'll meet at work.

1. On your new repo's page, click the green **Code** button → **Codespaces** tab → **Create codespace on main**.
2. An editor opens in your browser, with **your repo already cloned** into it. The **terminal** is the panel at the bottom. Don't see it? Press **Ctrl + `** (the backtick key, top left of most keyboards).

> Free GitHub accounts include enough monthly Codespaces time for this lesson many times over. When you're done, go to [github.com/codespaces](https://github.com/codespaces), click **⋯** next to your codespace and **Delete** it, so it doesn't use up your free storage. Your pushed work stays safe in your repo.

### Get the lesson files: `git clone` and `cp`
`git clone` copies a repo from GitHub onto the machine you're on. It's the first thing you'll do on any new project at work. Clone the lesson repo into your home folder (`~` means "my home folder"):

```bash
git clone https://github.com/sheshipsdata/learn ~/learn
```
Now copy this lesson into **your** repo. `cp -r` copies a folder and everything inside it (`-r` = **r**ecursive), and `.` means "right here":
```bash
cp -r ~/learn/lessons/command-line .
```

### Find your way around: `pwd`, `ls`, `cd`
The terminal is always **in** one folder, like a file window that's open to one place.

| Command | What it does | Think of it as |
|---|---|---|
| `pwd` | **p**rint **w**orking **d**irectory: where am I? | "show me the address bar" |
| `ls` | **l**i**s**t what's in this folder | "show me what's here" |
| `cd learn` | **c**hange **d**irectory into `learn` | double-clicking a folder |
| `cd ..` | go up one folder (`..` means "the folder above") | the back button |

```bash
pwd
ls
cd command-line
ls
```
```
/workspaces/de-practice
README.md  command-line
README.md  answers-template.txt  api  check.sh  discord-thread.md  landing
```
You started in your repo's folder, `/workspaces/de-practice`, and moved into `command-line`.

💡 **Two habits that save hours:**
- Press **Tab** while typing a file or folder name and the terminal finishes it for you. If nothing happens, press Tab twice to see the choices.
- Press **↑** to bring back your last command. Edit it and press Enter instead of retyping.

---

## Part 1: Create, write and edit a file

A CSV is **just text**. You can make one with nothing but the terminal. Make sure you're in `command-line` (check with `pwd`).

### Create an empty file: `touch`
```bash
touch notes.txt
ls
```
`touch` makes an empty file (or, if it already exists, just updates its timestamp). Handy, but most of the time you'll create a file by writing something into it:

### Create a file and write to it: `>`
`echo` prints text. `>` takes whatever a command prints and **writes it into a file** instead of the screen. If the file doesn't exist, `>` creates it.

```bash
echo "id,name" > people.csv
cat people.csv
```
```
id,name
```
`cat` prints a whole file to the screen. Use it on small files only.

### Add to a file: `>>`
⚠️ **`>` replaces everything in the file.** Run `echo "1,Ada" > people.csv` and your header is gone. To **add a line to the end**, use `>>`:

```bash
echo "1,Ada" >> people.csv
echo "2,Grace" >> people.csv
cat people.csv
```
```
id,name
1,Ada
2,Grace
```
Memory trick: **one arrow writes over, two arrows add on.**

(Did you use `>` by mistake? Start again from `echo "id,name" > people.csv`.)

### Edit a file: `nano`
`nano` is a small text editor that runs **inside** the terminal. It's on almost every Linux machine, including the servers you'll log into at work, where there's no mouse and no editor window.

```bash
nano people.csv
```
1. Use the **arrow keys** to move to the end of the last line (`2,Grace`) and press **Enter**.
2. Type `3,Katherine`.
3. Save: **Ctrl + O**, then **Enter** (O for "write **O**ut").
4. Exit: **Ctrl + X**.

The shortcuts are listed at the bottom of the nano screen: `^` means Ctrl.

```bash
cat people.csv
```
```
id,name
1,Ada
2,Grace
3,Katherine
```

> **In a codespace you can also type `code people.csv`** to open the file in the editor above the terminal. Fine for today, but learn `nano` too: on a server, it's often all you have.

### Copy, rename, delete
| Command | What it does |
|---|---|
| `cp a.csv b.csv` | **c**o**p**y `a.csv` to a new file `b.csv` |
| `mv a.csv b.csv` | **m**o**v**e = rename `a.csv` to `b.csv` (or `mv a.csv folder/` to move it) |
| `rm b.csv` | **r**e**m**ove `b.csv` |
| `mkdir backups` | **m**a**k**e a new **dir**ectory (folder) |

⚠️ **`rm` has no trash can.** The file is gone for good. Run `ls` first and read the name twice.

### Set up your answers file
Make your own copy of the answer sheet. You'll fill it in as you go.
```bash
cp answers-template.txt answers.txt
```

---

## Part 2: A first look at a file

```bash
cd landing
ls -lh
```
`-l` means the **l**ong list (sizes, dates) and `-h` makes sizes **h**uman-readable (1.2K instead of 1198):
```
-rw-r--r-- 1 codespace codespace  276 Dec 15 19:42 manifest.txt
-rw-r--r-- 1 codespace codespace 1.2K Dec 15 19:42 tickets_2026-12-01.csv
-rw-r--r-- 1 codespace codespace 1.3K Dec 15 19:42 tickets_2026-12-02.csv
...
```
The number before the date is the **file size**. Your dates will be different. A ticket vendor sends one file a day. `manifest.txt` is their note saying how many rows each file should have:
```bash
cat manifest.txt
```

### Look at the top and bottom: `head`, `tail`
A real file can have millions of rows. **Never `cat` a file you haven't sized up.** Look at a few lines instead:
```bash
head -n 3 tickets_2026-12-01.csv
```
```
ticket_id,event_id,venue,section,price,sold_at
T3001,E103,Riverside Hall,Floor,30.00,2026-12-01T16:17:00
T3002,E105,The Lantern,GA,35.00,2026-12-01T21:14:00
```
`head` shows the first lines and `tail` the last. `-n 3` means 3 lines. Check the **bottom** of a file too: that's where a file cut off mid-upload shows it.

### Count the rows: `wc -l`
`wc -l` counts **l**ines (wc = **w**ord **c**ount):
```bash
wc -l tickets_2026-12-01.csv
```
```
21 tickets_2026-12-01.csv
```
21 lines, but **one of them is the header**, so 20 rows of data. To skip the header, start reading at line 2 with `tail -n +2`:
```bash
tail -n +2 tickets_2026-12-01.csv | wc -l
```
```
20
```

### The pipe: `|`
That `|` is the most useful character in the terminal. It means **"take what the first command prints and feed it into the next one."**

`tail -n +2 file | wc -l` reads as: *print everything from line 2 on, then count those lines.*

Each command does one small job, and the pipe chains them together, like an assembly line. Nearly everything in Part 3 is a pipe.

✏️ **Answers so far.** Open your answer sheet with `nano ../answers.txt` (`..` because it's one folder up) and fill in:
- `empty_file`: which file has nothing in it? (look at the sizes)
- `unfinished_file`: which file is still uploading? (look at the names, then its last 2 lines)
- `rows_dec05`: how many **data** rows does `tickets_2026-12-05.csv` have?

---

## Part 3: Find the problems

### Search inside files: `grep`
`grep` prints every line that **contains** some text. Add `-c` to **c**ount the lines instead, or `-n` to show line **n**umbers.
```bash
grep "The Lantern" tickets_2026-12-01.csv
grep -c "The Lantern" tickets_2026-12-01.csv
```
```
7
```
Give it several files with `*` (a **wildcard**, meaning "anything") and it counts in each one:
```bash
grep -c "The Lantern" *.csv
```
```
tickets_2026-12-01.csv:7
tickets_2026-12-02.csv:8
...
```
A `^` at the start of the search means **"at the start of a line."** So `grep -c '^ticket_id' *.csv` counts how many lines **start** with the header. That should be exactly 1 per file.

✏️ Fill in:
- `missing_price_dec01`: how many rows in `tickets_2026-12-01.csv` have **no price**? Hint: when a column is empty, two commas sit next to each other: `,,`
- `repeated_header_file`: which file has the header **more than once**? (Then compare its row count with `manifest.txt`. What happened?)

### Pull out one column: `cut`
`cut -d, -f1` means: split each line at the commas (**d**elimiter `,`) and keep **f**ield 1:
```bash
head -n 3 tickets_2026-12-01.csv | cut -d, -f1,5
```
```
ticket_id,price
T3001,30.00
T3002,35.00
```

### Find duplicates: `sort | uniq`
`uniq` compares each line with the one **right above it**, so it only spots copies that sit next to each other. That's why you `sort` first: sorting puts copies side by side.
- `uniq -c` **c**ounts how many times each value appears
- `uniq -d` prints only the values that appear more than once (**d**uplicates)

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
Read it left to right: skip the header → keep column 2 (`event_id`) → sort → count each value. That's `SELECT event_id, COUNT(*) ... GROUP BY event_id`, in one line.

✏️ Fill in:
- `duplicate_ticket`: which `ticket_id` appears twice in `tickets_2026-12-03.csv`? Once you have it, `grep` for it to see both rows.

### Check every row has the same shape: `awk`
`awk` reads a file one line at a time. With `-F,` it splits each line at the commas, and `NF` is the **n**umber of **f**ields (columns) on that line. Count how many lines have each number of columns:
```bash
awk -F, '{print NF}' tickets_2026-12-01.csv | sort | uniq -c
```
```
     21 6
```
21 lines, all with 6 columns. In a healthy file, there's only one line of output. Print just the rows that **don't** have 6 columns:
```bash
awk -F, 'NF != 6' tickets_2026-12-01.csv
```
(No output = no bad rows.)

✏️ Fill in:
- `extra_comma_ticket`: one file has a row with the wrong number of columns. Which `ticket_id` is it, and why?

### See invisible characters: `cat -A`
Some problems don't show up on screen. `cat -A` shows **a**ll the hidden characters: every line ending appears as `$`, and a **Windows** line ending appears as `^M$`. Windows ends each line with two invisible characters; Linux uses one. The extra one can end up glued to the last column (`sold_at`) and break date parsing.
```bash
head -n 2 tickets_2026-12-01.csv | cat -A
```
```
ticket_id,event_id,venue,section,price,sold_at$
T3001,E103,Riverside Hall,Floor,30.00,2026-12-01T16:17:00$
```
✏️ Fill in:
- `windows_file`: which file has Windows line endings?

### Read a compressed file: `zcat`
`.gz` files are compressed (zipped). `zcat` prints what's inside **without unzipping it to disk**, so you can pipe it like any other file:
```bash
zcat tickets_2026-12-08.csv.gz | head -n 3
```
✏️ Fill in:
- `gz_rows`: how many data rows are in the `.gz` file? Does it match `manifest.txt`?

---

## Part 4: Call an API: `curl` and `jq`

An **API** is a web address that sends back data instead of a web page, usually as **JSON**. `curl` fetches a web address from the terminal. `-s` keeps it **s**ilent (no progress bar):
```bash
curl -s https://raw.githubusercontent.com/sheshipsdata/learn/main/lessons/command-line/api/events.json
```
The output is a wall of text. `jq` is a tool for reading JSON. Pipe into it:
```bash
curl -s https://raw.githubusercontent.com/sheshipsdata/learn/main/lessons/command-line/api/events.json | jq '.[0]'
```
```json
{
  "event_id": "E101",
  "artist": "Nova Reign",
  "venue": "Riverside Hall",
  "date": "2026-12-19",
  "capacity": 1200
}
```
Typing that URL every time gets old. Save the response to a file with `>`, the same as in Part 1:
```bash
curl -s https://raw.githubusercontent.com/sheshipsdata/learn/main/lessons/command-line/api/events.json > events.json
```
| `jq` filter | What it means | Output |
|---|---|---|
| `jq 'length' events.json` | how many items in the list? | `6` |
| `jq '.[0]' events.json` | the first item (counting starts at 0) | the block above |
| `jq -r '.[] \| .artist' events.json` | for every item (`.[]`), print its `artist` (`-r` = plain text, no quotes) | one artist per line |
| `jq '.[] \| select(.capacity > 1000)' events.json` | only the items where a condition is true, like `WHERE` | the big venues |

A **missing** field in JSON comes back as `null`.

✏️ Fill in:
- `no_venue_event`: which event's JSON has **no venue**?

> `jq: command not found`? Install it with `sudo apt-get update && sudo apt-get install -y jq`. Can't reach the URL? The same file is in this folder: use `../api/events.json`.

---

## Part 5: Check your answers ✅
Save `answers.txt` (Ctrl+O, Enter, Ctrl+X), then run:
```bash
bash ../check.sh
```
(From the `command-line` folder itself, it's `bash check.sh`.) Each answer gets a ✅ or a hint. Fix and rerun until you see 🎉.

<details>
<summary>💡 Hints (open one at a time)</summary>

- `empty_file`: in `ls -lh`, the size column. Which one is `0`?
- `unfinished_file`: one name doesn't end in `.csv` or `.gz`. `tail -n 2` on it shows a line cut off mid-word.
- `rows_dec05`: `tail -n +2 tickets_2026-12-05.csv | wc -l`
- `missing_price_dec01`: `grep -c ',,' tickets_2026-12-01.csv`. Use `-n` instead of `-c` to see which rows.
- `repeated_header_file`: `grep -c '^ticket_id' *.csv`, then `grep -n '^ticket_id'` on that file.
- `duplicate_ticket`: `cut -d, -f1 tickets_2026-12-03.csv | sort | uniq -d`
- `extra_comma_ticket`: `awk -F, 'NF != 6' tickets_2026-12-04.csv`
- `windows_file`: `head -n 2` each file and pipe into `cat -A`. Look for `^M$`.
- `gz_rows`: `zcat tickets_2026-12-08.csv.gz | tail -n +2 | wc -l`
- `no_venue_event`: `jq '.[] | select(.venue == null)' events.json`
</details>

---

## Part 6: Save your work to your repo
Right now your work only lives in the codespace. Delete the codespace and it's gone. **git** saves it to your repo on GitHub, in three steps: pick the files, label the save, send it.

```bash
cd /workspaces/de-practice
git status
```
`git status` shows what changed since the last save. Your `command-line` folder is listed as **untracked**: git sees it but isn't saving it yet.

| Step | Command | Think of it as |
|---|---|---|
| 1. pick what to save | `git add command-line` | putting files in a box |
| 2. save, with a label | `git commit -m "Command-line lesson: found 10 problems"` | sealing the box and writing on it |
| 3. send it to GitHub | `git push` | mailing the box |

```bash
git add command-line
git commit -m "Command-line lesson: found 10 problems"
git push
```
Refresh your repo's page on GitHub: your `command-line` folder is there, with your `people.csv` and `answers.txt`. Run `git log --oneline` to see your saves, newest first.

> Asked who you are? Run `git config --global user.name "Your Name"` and `git config --global user.email "you@example.com"` once, then commit again.

Every pipeline you build from here can live in this repo. Commit early, commit often.


## Bonus
1. `wc -l` on `tickets_2026-12-02.csv` gives 22, but the manifest says 20 rows. Explain the difference using what you found.
2. The vendor's manifest says the Dec 3 file has 19 rows, and it does. Why is that still not good news?
3. Write the rows from all the `.csv` files into **one** file, `all.csv`, with **one** header on top. (Hint: `head -n 1` one file `>` `all.csv`, then `tail -n +2 -q` all of them `>>` `all.csv`. Is the result clean? Which problems came along?)

---

## Cheat sheet
| Question | Command |
|---|---|
| where am I / what's here? | `pwd` · `ls -lh` |
| move around | `cd folder` · `cd ..` |
| create / write / add to a file | `touch f` · `echo "x" > f` · `echo "x" >> f` |
| edit a file | `nano f` (Ctrl+O save, Ctrl+X exit) |
| copy / rename / delete | `cp a b` · `mv a b` · `rm a` |
| first and last lines | `head -n 5 f` · `tail -n 5 f` |
| how many rows? | `tail -n +2 f \| wc -l` |
| which lines contain X? | `grep "X" f` · `grep -c` (count) · `grep -n` (line numbers) |
| one column | `cut -d, -f2 f` |
| count each value | `cut -d, -f2 f \| sort \| uniq -c` |
| duplicates | `cut -d, -f1 f \| sort \| uniq -d` |
| same number of columns on every row? | `awk -F, '{print NF}' f \| sort \| uniq -c` |
| hidden characters | `head -n 2 f \| cat -A` (`^M$` = Windows) |
| inside a .gz | `zcat f.gz \| head` |
| call an API | `curl -s URL \| jq '.'` |
| save to GitHub | `git add f` · `git commit -m "msg"` · `git push` |

**Same checks, after the data is loaded:** [Back-pocket queries](../back-pocket-queries/).

📚 **Go deeper:** *Version control, environments and CI/CD* (Module 5) in the Data Engineer Roadmap at [prep.sheshipsdata.com](https://prep.sheshipsdata.com).
