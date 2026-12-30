#!/usr/bin/env bash
# Three original roots per GB10, two CPU threads, independent cold tables.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")/.." && pwd)
repo=$(cd "$d/../../../../.." && pwd)
w=$(realpath "$1")
r=$2
[[ $r =~ ^[0-3]$ ]]
mkdir "$3";cd "$3"
awk -v r="$r" '(NR-1)%4==r' "$d/roots" >roots
awk -f "$d/patch.awk" "$d/../trace.cpp" >trace.cpp
c++ -std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search" -I"$w/jobs" trace.cpp -o trace
ulimit -c 0;ulimit -v 5000000
bash "$d/batch.sh" run roots 96000000
cat run/{0,1}.time
touch DONE
