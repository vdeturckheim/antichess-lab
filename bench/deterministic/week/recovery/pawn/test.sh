#!/usr/bin/env bash
# Offline agreement test on the archived data. No GPU or private book.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
bash "$p/merge.sh" "$w" report
r=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5
base=${r}c4d5d8d5
awk '{n+=$3}END{if(NR!=5806||n!=2831864)exit 1}' report/all.sign
printf '%s\t1\t53397\n' "${r}c6d5" |grep -Fxf - report/all.sign
printf '%s\t1\t8828\n' "${base}c6e8d5a2a1a2c8d7" |grep -Fxf - report/all.sign
printf '%s\tw\t5\t4\t0\t1\n' "$r" |grep -Fxf - report/coverage
printf '%s\tw\t4\t2\t0\t2\n' "$base" |grep -Fxf - report/coverage
printf '%s\n' "$base"{c6e8,c6c7}d5a2a1a2 |"$w/check" --positions |
    "$w/expand" |cut -f1 >parents
for limit in 1 2;do
    bash "$p/advance.sh" "$w" report "$limit" "plan$limit" <parents
    if grep -q "^${base}c6e8d5a2a1a2c8d7" "plan$limit/jobs";then exit 1;fi
    "$w/check" --positions <"plan$limit/jobs" >/dev/null
done
[[ $(wc -l <plan1/jobs) == 14 && $(wc -l <plan2/jobs) == 164 ]]
"$w/book" scratch.db check
bash "$p/share.sh" "$w" report "$tmp/scratch.db"
printf '%s\n' "${base}c6e8d5a2a1a2c8d7" |"$w/book" scratch.db probe >hit
"$w/check" <hit >hit.sign
"$w/bits" <hit |cmp - hit.sign
[[ $(wc -l <hit.sign) == 1 ]]
echo 'corruption' >>report/all
if bash "$p/advance.sh" "$w" report 1 invalid <parents 2>/dev/null;then exit 1;fi
if bash "$p/share.sh" "$w" report "$tmp/scratch.db" 2>/dev/null;then exit 1;fi
echo 'PASS paired replays, parent selection, checked book and checksum rejection'
