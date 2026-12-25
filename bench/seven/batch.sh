#!/usr/bin/env bash
# Each pair needs its complete run.sh checkpoint, including smaller ranks.
set -euo pipefail
d=build/seven
mkdir -p "$d"
src=bench/seven
g++ -std=c++20 -O3 "$src/certs/export.cpp" -o "$d/export"
g++ -std=c++20 -O3 "$src/certs/check.cpp" -o "$d/check"
for pair in "$@";do
 if [[ ! -s $d/data/$pair.csv ]];then
   echo "missing prerequisite $pair" >&2
   exit 1
 fi
 echo "$pair"
 bash "$src/large.sh" "$pair"
done
