#!/usr/bin/env bash
set -euo pipefail
d=build/frontier
f=bench/frontier
mkdir -p "$d"
for cmd in expand merge join;do
 c++ -O3 -std=c++20 "$f/$cmd.cpp" -o "$d/$cmd"
done
suites=(layered depth2 deeper deeper3 rook minor)
for s in "${suites[@]}";do
 bash "$f/replay.sh" "$s"
 mkdir -p "$d/$s"
 tar -C "$d/$s" -xzf "$f/results/$s/proofs.tar.gz"
done
bash "$f/chain.sh"
bash "$f/index.sh" "${suites[@]}" >"$d/verified.tsv"
IFS=$'\t' read -r key fen <"$f/resolve.tsv"
"$d/join" "$key" "$fen" w <"$d/verified.tsv" >"$d/c5.json"
test "$(build/replay "$fen" "$d/c5.json")" = win,10827
bash "$f/lift.sh" 13 f7g8 small13 deeper layered
