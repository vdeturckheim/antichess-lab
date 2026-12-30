#!/usr/bin/env bash
# Derive all legal moves, including the separate 19...Ng6 branch.
# Small trees can be ingested by the JSON book. Never truncate a DAG
# at the unfolding limit or treat an omitted proof as a result.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3";cd "$3"
key=$(cat "$d/../root")g3g4a5b4c3b4h8d8g4g5
echo "$key"|"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
[[ $(wc -l <legal) == 26 ]]
grep -vx "${key}e7g6" legal >survey
for r in 0 1;do
    p=$d/rank$r
    awk -v i="$r" '(NR-1)%2==i{print substr($1,length($1)-3)}' survey|cmp - <(cut -f1 "$p/results")
    awk -v k="$key" '$2==0{print k $1 "\t1"}' "$p/results" |cmp - "$p/manifest"
    mkdir "rank$r"
    zstd -qdc "$p/streams.tar.zst"|tar -xf - -C "rank$r"
    for tool in verify verifybits;do
        "$white/$tool" "rank$r" <"$p/manifest"|cmp - "$p/sign.tsv"
    done
    awk '$2!=1||NF!=6{exit 1}{print $1}' "$p/sign.tsv" >>verified
    awk '$3<=1000000{print $1 "\t1";next}{print $1 "\t0"}' "$p/sign.tsv" >flags
    mkdir "small$r"
    while read -r i;do ln "rank$r/$i.dag" "small$r/$i.dag";done < <(awk '$2{print NR}' flags)
    "$white/verify" "small$r" --unfold 1000000 <flags >>trees
done
"$w/check" <trees >signs
"$w/bits" <trees |cmp - signs
awk '$2!=1{exit 1}END{if(NR!=11)exit 1}' signs
sort -u verified >closed
[[ $(wc -l <closed) == 12 ]]
comm -23 survey closed >open
[[ $(wc -l <open) == 13 ]]
wc -l closed open trees
