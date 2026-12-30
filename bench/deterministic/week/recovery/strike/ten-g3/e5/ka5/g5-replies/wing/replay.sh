#!/usr/bin/env bash
# Generate legal move sets, replay every JSON witness and verify a
# separate finite White DAG on the three distinct full histories.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_BIN WHITE_DAG_BIN NEW_DIR' >&2; exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
a=$(realpath "$2")
mkdir "$3"
cd "$3"
base=$(cat "$d/../../root")
[[ $base == *b6a5d2c3g8e7 ]]
canonical=${base}g3g4a5b4c3b4h8d8g4g5
gzip -dc "$d/black.tsv.gz" >black
gzip -dc "$d/white.tsv.gz" >white
cat black white >both
cat "$d/split/known.tsv" "$d/split/"{1,2,3,4}.tsv |sort >raw
sort black >sorted
comm -23 raw sorted >unseen
[[ ! -s unseen && $(wc -l <raw) == 99 ]]
awk 'length($1)%8!=5 {exit 1}' black
awk 'length($1)%8!=1 {exit 1}' white
zstd -qdc "$d/rd2.zst" >1.dag
for line in "${base}g3g4a5b4c3b4h8d8" \
            "${base%????????????}g8e7d2c3b6a5g3g4a5b4c3b4h8d8" \
            "${base%????}a5b4c3b4g8e7g3g4h8d8"; do
    echo "${line}g4g5"
done >heads
while read -r k; do
    awk -v from="$canonical" -v to="$k" 'index($0,from)!=1{exit 1}{print to substr($0,length(from)+1)}' both
done <heads >all
"$w/check" <all >signed
"$w/bits" <all |cmp - signed
awk '$2!=1{exit 1}{print $1}' signed >covered
for i in 2 3; do ln 1.dag "$i.dag"; done
awk '{print $1 "a7a5b4a5d8d2\t1"}' heads >manifest
for b in verify verifybits;do
    "$a/$b" . <manifest >"$b.tsv"
    cmp "$d/rd2.sign" "$b.tsv"
done
awk '$2!=1{exit 1}{print $1}' verify.tsv >>covered
sort covered >known
check(){
    local pos=$1 n=$2 total=$3
    printf '%s\n' "$pos" | "$w/check" --positions | "$w/expand" | cut -f1 |sort >legal
    [[ $(wc -l <legal) == "$total" ]]
    [[ $(comm -12 legal known|wc -l) == "$n" ]]
    comm -23 legal known
}
while read -r k; do
    check "${k}a7a5b4a5" 23 24
    check "${k}a7a5b4a5c8b8" 19 23
    check "${k}a7a6" 14 24
    check "${k}g7g6" 17 23
    check "${k}g7g6c4c5" 16 23
    check "${k}a7a5b4a5c8b8a5b5b8b5c4b5e7g6" 14 17
done <heads >missing
while read -r k; do
    for move in a5b5 a5b6 g5g6 a2d2;do
        echo "${k}a7a5b4a5c8b8$move"
    done
done <heads |sort >expected
sed -n "2,5p" missing |sort >first
sort "$d/split/keys" |cmp - first
awk 'NR%31>1&&NR%31<6' missing|sort|cmp - expected
echo 'Three histories checked. See missing for the gaps in each layer.'
