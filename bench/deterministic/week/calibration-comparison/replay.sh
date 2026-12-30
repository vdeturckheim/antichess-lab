#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../.." && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
for f in "$repo"/human/proofs/{d3,d4,e4}.json.gz \
    "$repo"/bench/hard-search/proofs/{Nf3,f4,h4}.json.gz \
    "$repo"/bench/hard-search/proofs/b4-whole-tree.dag.gz \
    "$repo"/bench/results/pressure/Nc3.json.gz \
    "$repo"/bench/c4root/plus/c2c4*.json.gz; do
    ln -s "$f" .
done
c++ -O3 -std=c++23 -I"$repo" "$d/walk.cpp" -o walk
bash "$d/controls.sh" "$w"
cmp reference.sign "$d/reference.sign"
cmp b4.sign "$d/b4.sign"
bash "$d/roots.sh" "$w" >roots
cat roots "$d/extra" >allkeys
cmp allkeys "$d/allkeys"
if [[ ${3:-} == search ]];then
    c++ -O3 -std=c++23 -I"$repo" -I"$repo/bench/hard-search" -I"$w/jobs" "$d/trace.cpp" -o trace
    bash "$d/run.sh" measured allkeys
    bash "$d/audit.sh" "$w" "$d" measured
    cmp <(cut -f1-15 raw.tsv) <(cut -f1-15 "$d/raw.tsv")
    cmp shortest <(zstd -qdc "$d/shortest.zst")
else
    zstd -qdc "$d/shortest.zst" >shortest
    "$w/check" <shortest >checked.tsv
    "$w/bits" <shortest|cmp - checked.tsv
    awk -f "$d/matrix.awk" allkeys checked.tsv "$d/raw.tsv" >matrix.tsv
fi
cmp checked.tsv "$d/checked.tsv"
cmp matrix.tsv "$d/matrix.tsv"
awk -f "$d/comparison.awk" matrix.tsv >comparison.tsv
cmp comparison.tsv "$d/comparison.tsv"
awk -v normalize=1 -f "$d/comparison.awk" matrix.tsv >normalized.tsv
cmp normalized.tsv "$d/normalized.tsv"
cat comparison.tsv
