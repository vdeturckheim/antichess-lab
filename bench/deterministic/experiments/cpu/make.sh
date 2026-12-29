#!/usr/bin/env bash
# Transform a private source copy. The live compact solver is never modified.
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../.." && pwd)
c="$repo/bench/hard-search/compact.cpp"
mkdir -- "$1"
out=$(realpath "$1")
cc=(c++ -std=c++23 -I"$repo" -I"$repo/bench/hard-search" -O3 -DHARD_SHORTCUT -DORDER_ROOT)
"${cc[@]}" "$c" -o "$out/base"
awk -v hdr="$d/updates.inc" '
   /  U cutoff =/ {print;print "  int discount = std::getenv(\"DISCOUNT\") ? std::stoi(std::getenv(\"DISCOUNT\")) : 0;";seen++;next}
   /    while \(!stopped/ {while((getline row < hdr)>0)print row;close(hdr);seen++}
   /      U rest = n.dn - v.pn;/ {print "      U rest = raw - v.pn;";seen++;next}
   /      visit\(choice, b.after/ {print "      visit(choice, b.after(v.get()), budget - rest, next, depth + 1);";seen++;next}
   /      n.dn = smaller\(infinity, rest/ {print "      raw = smaller(infinity, rest + v.pn);";print "      n.dn = aggregate(raw);";seen++;next}
   {print}
   END{if(seen!=5)exit 1}
' "$c" >"$out/weighted.cpp"
"${cc[@]}" "$out/weighted.cpp" -o "$out/weighted"
"${cc[@]}" "$repo/bench/deterministic/check.cpp" -o "$out/check"
