#!/usr/bin/env bash
# Cases selected AFTER inspecting results, excluded from aggregate timings.
set -eu
ulimit -c 0
d=build/complement
mkdir -p "$d"
export OMP_NUM_THREADS=20
engine=${ENGINE:-build/campaign/solver}
while read -r key fen;do
    echo "$key"
    printf '%s\t%s\n' "$key" "$fen" >"$d/input.tsv"
    "$engine" 4000000 3 cpu cpuOffers counter64 counter128 negamax32 <"$d/input.tsv" >"$d/$key.csv"
    "$engine" 40000000 3 cpu cpuOffers <"$d/input.tsv" >"$d/$key-large.csv"
    for mode in counter128 counter64 negamax32;do
        if awk -F, -v m="$mode" '$4==m && $9=="W"{ok=1} END{exit !ok}' "$d/$key.csv"; then
            SAVE_PROOF="$d/$key.json" "$engine" 4000000 0 "$mode" <"$d/input.tsv" >"$d/$key-export.csv"
            test -s "$d/$key.json"
            break
        fi
    done
    test -s "$d/$key.json"
done <tests/complement.tsv
c++ -O3 -std=c++20 tests/replay.cpp -o build/replay
while read -r key fen;do
    build/replay "$fen" "$d/$key.json"
done <tests/complement.tsv
