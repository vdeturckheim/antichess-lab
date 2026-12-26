#!/bin/bash
# From the repository root with bench/knight/white-dag.sh tools.
set -euo pipefail
cd "$(dirname "$0")"
root=../..
paths="$root/build/paths"
check="$root/build/knight/check"
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
while read -r i; do
    moves=$(awk -F, -v id="$i" '$2==id{print $3}' first-wave.csv)
    fen=$("$paths" fen "$start" $moves)
    stats=$("$check" "$fen" "$i.dag")
    [[ $stats == win,* ]]
    printf '%s,%s,%s\n' "$i" "$fen" "$stats"
done <ids
