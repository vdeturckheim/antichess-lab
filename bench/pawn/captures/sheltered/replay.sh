#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../../.."
export LC_ALL=C
src=bench/pawn/captures/sheltered
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
"${CXX:-c++}" -std=c++23 -Wall -Wextra -O3 "$src/check.cpp" -o "$work/geometry"
"${CXX:-c++}" -std=c++23 -Wall -Wextra -O3 "$src/../pair-check.cpp" -o "$work/pair-check"
gzip -dc "$src/five.csv.gz" >"$work/five.csv"
awk -F, -f "$src/substitute.awk" "$src/../ordered.csv" "$work/five.csv" "$src/six.csv" |cmp - "$src/ordered.csv"
awk -F, -f "$src/full.awk" "$work/five.csv" "$src/../ordered.csv" "$src/ordered.csv" |cmp - "$src/full.csv"
"$work/geometry" "$src/ordered.csv" <"$work/five.csv" >"$work/five"
gzip -dc "$src/six.uci.gz" | "$work/pair-check" "$src/six.csv" >"$work/six"
sort -u "$work/five" "$work/six" >"$work/queries"
test "$(wc -l <"$work/queries")" -eq 8262
if [[ $# == 0 ]];then
  cut -d' ' -f1 "$work/queries" |uniq
  echo 'Geometry and strategies checked. Supply Atlas 5 ranks to verify all leaves.' >&2
  exit 0
fi
bash "$src/leaves.sh" "$1" "$work" >"$work/verified"
test "$(wc -l <"$work/verified")" -eq 260
echo 'Verified all 8,262 five-piece leaves in 260 Atlas tables.'
