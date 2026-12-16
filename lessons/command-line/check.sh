#!/usr/bin/env bash
# ✅ Checks your answers for the command-line lesson. Run it from anywhere:
#   bash check.sh        (from lessons/command-line)
#   bash ../check.sh     (from lessons/command-line/landing)
# Don't edit this file.

DIR="$(cd "$(dirname "$0")" && pwd)"
ANSWERS="$DIR/answers.txt"
PEOPLE="$DIR/people.csv"
passed=0
total=0

ok()  { echo "✅ $1"; passed=$((passed + 1)); total=$((total + 1)); }
bad() { echo "❌ $1"; total=$((total + 1)); }

# ---- Part 1: people.csv -----------------------------------------------------
want_people=$'id,name\n1,Ada\n2,Grace\n3,Katherine'
if [ ! -f "$PEOPLE" ]; then
  bad "people.csv: not found in $DIR. Did you create it in the command-line folder? (Part 1)"
else
  got_people="$(tr -d '\r' < "$PEOPLE" | sed -e 's/[[:space:]]*$//' | sed -e '/^$/d')"
  if [ "$got_people" = "$want_people" ]; then
    ok "people.csv: a header and 3 rows. You created, wrote, appended and edited a file!"
  else
    lines=$(printf '%s\n' "$got_people" | wc -l | tr -d ' ')
    bad "people.csv: expected 4 lines (header + Ada, Grace, Katherine), found $lines. Run: cat people.csv"
  fi
fi

# ---- Parts 2-4: answers.txt -------------------------------------------------
if [ ! -f "$ANSWERS" ]; then
  bad "answers.txt: not found in $DIR. Make it with: cp answers-template.txt answers.txt"
  echo
  echo "$passed of $total passed."
  exit 1
fi

answer() {  # value for a key, with spaces and Windows line endings stripped
  grep -E "^[[:space:]]*$1[[:space:]]*=" "$ANSWERS" | tail -n 1 | cut -d= -f2- | tr -d '\r' \
    | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//'
}

check() {  # key, accepted answers (a|b), message if right, hint if wrong
  local got
  got="$(answer "$1")"
  if [ -z "$got" ]; then
    bad "$1: no answer yet. Open answers.txt with nano and fill it in."
  elif [[ "|$2|" == *"|$got|"* ]]; then
    ok "$1: $3"
  else
    bad "$1: '$got' isn't it. Hint: $4"
  fi
}

check empty_file "tickets_2026-12-06.csv" \
  "0 bytes. The vendor sent a file with nothing in it." \
  "ls -lh shows each file's size."
check unfinished_file "tickets_2026-12-07.csv.tmp|tickets_2026-12-07.csv" \
  "a .tmp file is still uploading. Never load it." \
  "which file has a different ending? Then: tail -n 2 on it."
check rows_dec05 "17" \
  "wc -l counts the header too, so you skipped it." \
  "tail -n +2 starts at line 2. Pipe it into wc -l."
check missing_price_dec01 "2" \
  "two rows have nothing between the commas where the price goes." \
  "an empty column looks like ,, so try grep -c ',,'"
check repeated_header_file "tickets_2026-12-02.csv" \
  "the header shows up again on line 13: two files glued together." \
  "grep -c '^ticket_id' landing/*.csv counts header lines in every file."
check duplicate_ticket "T3046" \
  "sold twice, at 09:42 and 21:40." \
  "cut -d, -f1 the Dec 3 file, then sort, then uniq -d"
check extra_comma_ticket "T3075" \
  "'Riverside Hall, East Wing' has a comma inside it, so that row has 7 columns." \
  "awk -F, 'NF != 6' prints the rows that don't have 6 columns."
check windows_file "tickets_2026-12-05.csv" \
  "every line ends in ^M\$ (Windows line endings)." \
  "head -n 2 each file into cat -A and look at the line endings."
check gz_rows "24" \
  "the vendor promised 25. One row is missing." \
  "zcat the .gz file, skip the header with tail -n +2, then wc -l"
check no_venue_event "E105" \
  "Null Island's event has no venue in the API response." \
  "jq '.[] | select(.venue == null)'"

echo
if [ "$passed" -eq "$total" ]; then
  echo "🎉 All $total passed! Post a ✅ in the lesson's Discord thread."
else
  echo "$passed of $total passed. Fix the ❌ lines and run the check again."
  exit 1
fi
