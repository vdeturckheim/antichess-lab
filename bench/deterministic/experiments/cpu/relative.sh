#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../.." && pwd)
c="$repo/bench/hard-search/compact.cpp"
mkdir -- "$1"
out=$(realpath "$1")
awk -v hdr="$d/relative.inc" '
  /^struct Compact [{]$/ {print;while((getline row < hdr)>0)print row;close(hdr);seen++;next}
  /    U us = shedCost/ {print "    U us = prior(b,b.turn), them = prior(b,b.turn ^ 1);";getline;seen++;next}
  /      U next = smaller\(phi,/ {print "      U next = smaller(phi, second + 1 + allowance(second, best, U(b.turn) == target) + (slack ? second / slack : 0));";seen++;next}
  {print}
  END{if(seen!=3)exit 1}
' "$c" >"$out/weighted.cpp"
c++ -std=c++23 -I"$repo" -I"$repo/bench/hard-search" -O3 -DORDER_ROOT -DHARD_SHORTCUT "$out/weighted.cpp" -o "$out/weighted"
ln -s ../v1/base "$out/base"
ln -s ../v1/check "$out/check"
