#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
export COMPACT=$d/four-wide
sed -n '8p' "$d/ep5.tsv" >"$d/current"
: >"$d/white.tsv"
i=0
for m in $(grep -o '"move":"...."' "$d/ep5/8.json" |cut -d'"' -f4);do
  if ((i%2==0));then cat "$d/current" >>"$d/white.tsv";fi
  "$d/expand" <"$d/current" |awk -v m="$m" 'substr($1,length($1)-3)==m' >"$d/nxt"
  test "$(wc -l <"$d/nxt")" -eq 1
  mv "$d/nxt" "$d/current"
  i=$((i+1))
done
test "$i" -eq 22
"$d/expand" <"$d/white.tsv" |awk 'length($1)>76' >"$d/line.tsv"
TARGET_COLOR=black bash bench/frontier/deep.sh line 18000000 14 8 2 "$d/line.tsv"
