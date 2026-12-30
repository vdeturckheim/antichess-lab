#!/usr/bin/env bash
# Reconstruct the incoming schedule and try all four boards under every
# compatible pending history, starting from the original checked siblings.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
d=$(cd "$(dirname "$0")/.." && pwd)
w=$(realpath "$1")
base=$(realpath "$2")
mkdir "$3";cd "$3"
zstd -qdc "$d/additions.tsv.zst" >first
bash "$d/attach.sh" "$w" "$base" "$PWD/first" before
cmp "$d/queue" before/queue
for rank in 0 1 2 3;do
    p="$d/gpu/$rank"
    awk -v i="$rank" '(NR-1)%4==i' before/queue |cmp - <(cut -f1 "$p/scores.tsv")
    gzip -dc "$p/proofs.gz" >>batch
done
awk 'FILENAME==ARGV[1]{seen[$1]=1;next}!($1 in seen) || used[$1]++{exit 1}
    END{if(FNR!=4)exit 1}' before/queue batch
cat first batch >all
bash "$d/attach.sh" "$w" "$base" "$PWD/all" after
cmp <(cut -f1 batch|sort) <(tail -4 after/additions.signs|cut -f1|sort)
sort before/queue >a
sort after/queue >b
comm -23 a b >removed
wc -l before/queue after/queue removed
