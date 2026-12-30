#!/usr/bin/env bash
# Reconstruct the 19.g5 cut. A sign compares the winner to the side
# to move at the exact history, including the opening prefix.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
root=$(cat "$d/../../root")g3g4a5b4c3b4h8d8g4g5
awk -v k="$root" 'index($1,k)!=1||length($1)!=153||seen[$1]++{exit 1} END{if(NR!=12)exit 1}' "$d/remaining"
"$w/check" --positions <"$d/remaining"|"$w/expand"|cut -f1|sort >all
for r in 0 1 2 3;do
    dir=$d/rank$r
    cat "$dir/assigned" >>requested
    gzip -dc "$dir/trees.gz" >>trees
    cat "$dir/scores.tsv" >>scores
done
sort requested |cmp - all
cut -f1 scores|sort|cmp - all
"$w/check" <trees >sign
"$w/bits" <trees|cmp - sign
awk '$2!=1||seen[$1]++{exit 1}{print $1}' sign|sort >checked
comm -13 all checked |cmp - /dev/null
comm -23 all checked >left
[[ $(wc -l <all) == 173 && $(wc -l <checked) == 111 ]]
awk 'FILENAME==ARGV[1] {++t[substr($1,150,4)];next}
     {++u[substr($1,150,4)]}
     END{for(m in t) print m,t[m]-u[m],t[m],u[m]+0}' all left|sort >counts
cat counts
for r in 0 1 2 3;do
    f=$d/rank$r/retry/scores.tsv
    awk -v r="$r" '(NR-1)%4==r' left|cmp - <(cut -f1 "$f")
    awk 'NF!=11||$5!=0||$6!=40500000||$11!=0{exit 1}' "$f"
done
