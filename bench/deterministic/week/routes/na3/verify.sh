#!/usr/bin/env bash
# Reuse the verified 11.Na3 siblings and replace Black's 14th move.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
bin=${A4_BIN:-$tmp}
if [[ -z ${A4_BIN:-} ]]; then
    c++ -std=c++23 -O3 -I"$repo" "$d/../../../check.cpp" -o "$bin/check"
    c++ -std=c++23 -O3 -I"$repo" "$d/../../shortcut/bits.cpp" -o "$bin/bits"
fi
c++ -std=c++23 -O3 -I"$repo" "$d/../../a4/siblings.cpp" -o "$tmp/siblings"
root=xc2c4b7b5c4b5d7d6a2a4c8h3g1h3b8c6b5c6g7g5h3g5d8b8g5f7b8b2c1b2e8f7b2h8e7e5h8e5d6e5b1a3
mapfile -t holes < "$d/tips.txt"
[[ ${#holes[@]} == 2 && ${holes[0]} == "$root"* && ${holes[1]} == "$root"* ]]
from=${holes[0]:0:109}
to=${holes[1]:0:109}
[[ $from != "$to" && ${holes[0]:109} == "${holes[1]:109}" ]]
"$tmp/siblings" "$root" "$tmp/parents" < "$d/tips.txt" | sort > "$tmp/wanted"

# Each row starts with a full-history key. Copy only that prefix, then
# independently replay all moves including the en passant capture.
twins() {
    awk -F'\t' -v a="$from" -v b="$to" 'index($1,a)!=1{exit 1}
        {print; print b substr($0,length(a)+1)} END{if(!NR)exit 1}'
}
audit() {
    "$bin/check" < "$1" > "$tmp/signs"
    "$bin/bits" < "$1" | cmp - "$tmp/signs"
    cut -f1 "$tmp/signs" | sort | cmp - "$2"
    awk '$2!=1{exit 1} {n+=$3}
        END{if(!NR)exit 1; print NR, "wins across", n, "nodes"}' "$tmp/signs" >&2
}
gzip -dc "$d/../../a4/closed.tsv.gz" |
    awk -F'\t' -v k="$root" 'index($1,k)==1 && length($1)<=109' > "$tmp/closed"
gzip -dc "$d/branch.tsv.gz" | twins >> "$tmp/closed"
audit "$tmp/closed" "$tmp/wanted"

for hole in "${holes[@]}"; do
    for move in e7d6 e7d7 e7d8 e7e6 e7e8 e7f6 e7f7 e7f8 h7h5 h7h6; do
        echo "$hole$move"
    done
done | sort > "$tmp/refuted"
gzip -dc "$d/refuted.tsv.gz" | twins > "$tmp/white"
audit "$tmp/white" "$tmp/refuted"

if [[ -z ${A4_BIN:-} ]]; then
    c++ -std=c++23 -O3 "$d/../../../combine/combine.cpp" -o "$bin/combine"
fi
cut -c1-153 "$d/tips.txt" > "$tmp/losing-move"
cat "$d/tips.txt" "$tmp/losing-move" > "$tmp/both"
"$bin/combine" "$tmp/both" "$tmp/white" > "$tmp/trees"
"$bin/check" < "$tmp/trees" > "$tmp/checked"
"$bin/bits" < "$tmp/trees" | cmp - "$tmp/checked"
cut -f1 "$tmp/checked" | sort | cmp - <(sort "$tmp/both")
awk '(length($1)==157 && ($2!=-1 || $3!=26029)) ||
     (length($1)==153 && ($2!=1 || $3!=26030)){exit 1}' "$tmp/checked"
cat "$tmp/checked" >&2
cat "$tmp/trees"
