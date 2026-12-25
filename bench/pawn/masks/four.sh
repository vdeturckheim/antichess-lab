#!/usr/bin/env bash
set -euo pipefail
d=build/pawn
r=bench/pawn/masks
mkdir -p "$d/rows"
c++ -std=c++20 -O3 "$r/four.cpp" -o "$d/four"
one(){
 local m=$1 a tmp
 [[ -s $d/rows/$m.csv ]] && return 0
 tmp=$(mktemp -d "$d/group.XXXXXXXX")
 for a in N B R Q K;do
   zstd -dfq "$d/five/${m}v$a.i16.zst" -o "$tmp/${m}v$a.i16"
 done
 grep -F "  ${m}v" bench/five/results/tables.sha256 | (cd "$tmp";sha256sum -c - >/dev/null)
 "$d/four" "$m" "$tmp" >"$tmp/out"
 mv "$tmp/out" "$d/rows/$m.csv"
 rm -rf "$tmp"
}
export d
export -f one
cut -d, -f1 bench/five/results/results.csv|grep -E '^....v.$' |cut -c1-4|LC_ALL=C sort -u |xargs -n1 -P "${THREADS:-2}" bash -ec 'one "$1"' _
test "$(ls "$d"/rows/*.csv |wc -l)" -eq 70
head -1 "$r/push.csv" >"$r/four.csv"
LC_ALL=C sort "$d"/rows/*.csv >>"$r/four.csv"
