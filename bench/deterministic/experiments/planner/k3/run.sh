#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../../../.." && pwd)
if [[ $# -ne 1 ]]; then
    echo "usage: bash run.sh NEW_OUTPUT_DIRECTORY" >&2
    exit 1
fi
mkdir -- "$1"
out=$(cd "$1" && pwd)
flags=(-std=c++23 -O3 -I"$repo" -I"$repo/bench/hard-search" -I"$out")
compiler=${CXX:-c++}
export LC_ALL=C
unset DISCOUNT ORDER_MOVE
# Use the existing relative-cost experiment. Only the private copy gets
# an additional target-side exclusion and the alternate export path.
awk -v hdr="$d/../../cpu/relative.inc" '
    /^struct Compact [{]$/ {
        print; while ((getline row < hdr) > 0) print row
        close(hdr); seen++; next
    }
    /    U us = shedCost/ {
        print "    U us = prior(b, b.turn), them = prior(b, b.turn ^ 1);"
        getline; seen++; next
    }
    /      U next = smaller\(phi,/ {
        print "      U next = smaller(phi, second + 1 + allowance(second, best, U(b.turn) == target) + (slack ? second / slack : 0));"
        seen++; next
    }
    /if \(depth >= cutoff .*repeats\(b, depth\)/ {
        sub(/repeats\(b, depth\)/, "k3::skip(b) || repeats(b, depth)")
        seen++
    }
    /^int main\(/ {seen++; exit}
    {print}
    END { if (seen != 5) exit 1 }
' "$repo/bench/hard-search/compact.cpp" > "$out/compact.inc"

"$compiler" "${flags[@]}" "$d/check.cpp" -o "$out/check"
"$compiler" "${flags[@]}" "$repo/bench/deterministic/check.cpp" -o "$out/position"
"$compiler" "${flags[@]}" "$d/build-table.cpp" -o "$out/build-table"
"$compiler" "${flags[@]}" "$d/solve.cpp" -o "$out/solve"
cd "$out"
echo "case,stage,result,prefix_plies,expanded_nodes,positions,choices,height,max_quiet,seconds" > replay.csv
for label in top f6 f6q; do
    prefix=$d/$label.txt
    if [[ $label == top ]]; then prefix=$d/prefix.txt; fi
    ./position --positions < "$prefix" | cut -f2 > "$label.fen"
    printf '%s,fixture,' "$label" >> replay.csv
    ./check "$prefix" "$d/$label.dag" >> replay.csv
done
# Exercise the actual independent verifier on an illegal move and a
# truncated stream as well as the positive fixture.
{ echo a1a1; tail -n +2 "$d/top.dag"; } > illegal.dag
sed '$d' "$d/top.dag" > short.dag
for bad in illegal short; do
    if ./check "$d/prefix.txt" "$bad.dag" > "$bad.log" 2>&1; then
        echo "invalid strategy was accepted" >&2
        exit 1
    fi
done
echo "positions,transitions,winning,seconds" > table.csv
./build-table table.bin >> table.csv
echo "case,mode,profile,status,expanded,slots,hits,exclusions,k3_exclusions,positions,search_seconds,export_seconds" > search.csv
for label in top f6 f6q; do
    prefix=$d/$label.txt
    if [[ $label == top ]]; then prefix=$d/prefix.txt; fi
    profile=14
    if [[ $label == f6q ]]; then profile=16; fi
    for mode in baseline k3; do
        table=table.bin
        if [[ $mode == baseline ]]; then table=-; fi
        printf '%s,' "$label" >> search.csv
        file=$label-$mode.dag
        rc=0
        ./solve "$table" "$file" "$profile" < "$label.fen" >> search.csv || rc=$?
        if [[ $mode == baseline && $rc == 2 ]]; then continue; fi
        if ((rc)); then exit "$rc"; fi
        printf '%s,%s,' "$label" "$mode" >> replay.csv
        ./check "$prefix" "$file" >> replay.csv
        if [[ $mode == k3 ]]; then cmp "$d/$label.dag" "$file"; fi
    done
done
cat table.csv search.csv replay.csv
