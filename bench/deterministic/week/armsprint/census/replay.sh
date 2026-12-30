#!/usr/bin/env bash
# Decode the archived choices and verify from the initial position.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: bash replay.sh WEEK_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../..")
repo=$(realpath "$week/../../..")
w=$(realpath "$1")
mkdir -- "$2"
out=$(realpath "$2")
cd "$out"
"${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$d/tree.cpp" -o trees
zstd -qdc "$d/trees.zst" | ./trees decode >proofs.tsv
"$w/check" <proofs.tsv >signs
"$w/bits" <proofs.tsv |cmp - signs
[[ $(wc -l <signs) == 594 ]]
# Regenerate all fourth-move obligations from the 115 known wins
# and the 479 signed siblings, retaining each distinct legal history.
"$w/book" replay.db add <proofs.tsv
awk '$2=="unknown"{print $1}' "$week/final/baseline.tsv" >seed
"$w/settle" replay.db seed
cmp "$d/roots.tsv" roots.tsv
cmp "$d/status.tsv" status.tsv
zstd -qdc "$d/gates.zst"|cmp - gates.tsv
bash "$week/final/prepare.sh" "$out/legacy"
: >none
"$w/assemble" report legacy none >coverage.tsv
cmp "$week/final/baseline.tsv" coverage.tsv
# Recover both the histories with one gap and the exact transpositions.
awk '$1==1{print $4}' gates.tsv|sort >single
cmp "$d/single" single
awk -F '\t' '{split($5,v," ");b=v[1]" "v[2]" "v[3]" "v[4]; if(b in first)print first[b],$4;else first[b]=$4}' gates.tsv |sort >pairs
cmp "$d/pairs" pairs
zstd -qdc "$d/history.zst" |awk -f "$d/count.awk" |sort |cmp - "$d/effort.tsv"
awk '$2!=1{exit 1}{rows[length($1)]++;n[length($1)]+=$3}
     END{if(rows[25]!=115||n[25]!=1975743||rows[29]!=479||n[29]!=5751983)exit 1}' signs
echo 'PASS 12/22 older Black wins, 115/219 White replies, 479 Black sibling wins, 37 single gaps, 16 pairs'
