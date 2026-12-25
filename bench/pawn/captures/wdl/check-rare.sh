#!/usr/bin/env bash
# Check the rare six-White strategies without using Syzygy.
set -euo pipefail
export LC_ALL=C
r=bench/pawn/captures/wdl
d=build/ternary
export dir=${1:?pass 4v1 rank directory}
mkdir -p "$d"
c++ -O3 -std=c++23 -DDECISIVE "$r/../pair-check.cpp" -o "$d/rare-check"
gzip -dc "$r/rare.uci.gz" | "$d/rare-check" "$r/rare.csv" >"$d/rare-leaves"
export d
# Each independent rank check also authenticates the uncompressed file.
cut -d' ' -f1 "$d/rare-leaves"|sort -u |xargs -P "${JOBS:-3}" -n1 bash -ec '
  set -o pipefail
  file="$dir/$1.i16"
  tmp=$(mktemp "$d/table.XXXXXXXX")
  trap "rm -f \"$tmp\"" EXIT
  zstd -dfqc "$file.zst" >"$tmp"
  expected=$(grep -F "  $1.i16" bench/five/results/tables.sha256 | cut -d" " -f1)
  test "$(sha256sum "$tmp" |cut -d" " -f1)" = "$expected"
  grep "^$1 " "$d/rare-leaves"|cut -d" " -f2- | "$d/rare-check" --leaves "$tmp"' _
echo "Verified $(wc -l <"$d/rare-leaves") distinct rank lookups"
