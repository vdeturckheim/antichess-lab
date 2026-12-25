#!/usr/bin/env bash
# Verify without Shakmaty or six-piece WDL. With no arguments, list
# the exact five-piece tables required and stop before checking leaves.
set -euo pipefail
cd "$(dirname "$0")/../../.."
src=bench/pawn/captures
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
"${CXX:-c++}" -std=c++23 -O3 -Wall -Wextra "$src/pair-check.cpp" -o "$temp/check"
awk -F, 'NR==FNR{if($3=="no") gaps[$1,$2]=1;next}
   FNR>1 {if(!gaps[$1,$2]) exit 1;delete gaps[$1,$2]}' "$src/gaps.csv" "$src/mixed.csv"
awk -F, -f "$src/minimum.awk" "$src/pairs.csv" "$src/five.csv" "$src/six.csv" "$src/mixed.csv" | cmp - "$src/minimum.csv"
awk -F, -f "$src/ordered.awk" "$src/small.csv" "$src/five.csv" "$src/six.csv" "$src/mixed.csv" | cmp - "$src/ordered.csv"
gzip -dc "$src/mixed.uci.gz" | "$temp/check" "$src/mixed.csv" >"$temp/queries"
cut -d" " -f1 "$temp/queries" | uniq >"$temp/classes"
if [[ $# == 0 ]]; then
  cat "$temp/classes"
  echo 'Partial replay only. Supply a directory of Atlas 5 archives to check the leaves.' >&2
  exit 0
fi
dir=$1
while read -r name;do
  file="$dir/$name.i16"
  if [[ ! -f "$file" ]]; then
    zstd -dfqc "$file.zst" >"$temp/table"
    file="$temp/table"
  fi
  expected=$(awk -v key="$name.i16" '$2==key{print $1}' bench/five/results/tables.sha256)
  test "$(sha256sum "$file" |cut -d" " -f1)" = "$expected"
  awk -v key="$name" '$1==key{print $2,$3}' "$temp/queries" |
    "$temp/check" --leaves "$file"
done < "$temp/classes"
echo "Validated $(wc -l <"$temp/queries") distinct Atlas leaves"
