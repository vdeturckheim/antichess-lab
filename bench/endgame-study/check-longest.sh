#!/usr/bin/env bash
set -euo pipefail
dir=${1:-build/clock-study/tables}
src=bench/endgame-study
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for name in NBKvK BBKvK NBBvK; do
  hash=$(awk -v file="tables/$name.i16" '$2==file{print $1}' data/pawnless-4-raw.sha256)
  test "${#hash}" -eq 64
  if command -v sha256sum >/dev/null; then
    printf '%s  %s\n' "$hash" "$dir/$name.i16" | sha256sum -c -
  else
    printf '%s  %s\n' "$hash" "$dir/$name.i16" | shasum -a 256 -c -
  fi
done
"${CXX:-c++}" -O3 -std=c++20 -fopenmp "$src/longest.cpp" -o "$tmp/longest"
"$tmp/longest" "$dir" "$tmp" --delay >"$tmp/longest-summary.csv"
for name in longest-positions longest-line longest-summary delay-line; do
  diff "$tmp/$name.csv" "$src/results/$name.csv"
done
gzip -dc "$src/results/five-clocks.csv.gz" >"$tmp/five.csv"
awk -F, 'NR==FNR{if($1=="NBBKvK"){n[$3,$2]=$4;m[$3,$2]=$5}next}
$1=="NBBKvK"&&(($2=="w"&&$3=="win")||($2=="b"&&$3=="loss")){r=int((100-$4+($2=="b"))/2);if(n[$2,r]+0 != $5-$6||m[$2,r]+0!=$11)bad++;c++}
END{print "NBBKvK comparisons=" c,"errors=" bad+0;if(c!=200||bad)exit 1}' "$tmp/longest-summary.csv" "$tmp/five.csv"
