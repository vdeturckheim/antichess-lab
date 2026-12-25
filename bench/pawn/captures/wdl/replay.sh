#!/usr/bin/env bash
# Check the exact six-White strategies without using Syzygy.
set -euo pipefail
export LC_ALL=C
r=bench/pawn/captures/wdl
d=build/ternary
export dir=${1:?pass 4v1 rank directory}
mkdir -p "$d"
c++ -O3 -std=c++23 -DDECISIVE "$r/../pair-check.cpp" -o "$d/replay"
awk -f "$r/needed.awk" "$r/results.csv" |cmp - "$r/needed.csv"
{ tail -n+2 "$r/exact.csv" | cut -d, -f1,2;cat "$r/open.csv"; } |sort |cmp - <(sort "$r/needed.csv")
gzip -dc "$r/exact.uci.gz" | "$d/replay" "$r/exact.csv" >"$d/leaves"
export d
# Each independent rank check also authenticates the uncompressed file.
cut -d' ' -f1 "$d/leaves"|sort -u |xargs -P "${JOBS:-3}" -n1 bash -ec '
  set -o pipefail
  file="$dir/$1.i16"
  tmp=$(mktemp "$d/table.XXXXXXXX")
  trap "rm -f \"$tmp\"" EXIT
  zstd -dfqc "$file.zst" >"$tmp"
  expected=$(grep -F "  $1.i16" bench/five/results/tables.sha256 | cut -d" " -f1)
  test "$(sha256sum "$tmp" |cut -d" " -f1)" = "$expected"
  grep "^$1 " "$d/leaves"|cut -d" " -f2- | "$d/replay" --leaves "$tmp"' _
echo "Verified $(wc -l <"$d/leaves") distinct rank lookups"
