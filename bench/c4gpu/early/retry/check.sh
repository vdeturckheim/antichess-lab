#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
c++ -std=c++23 -O2 rank.cpp -o "$d/rank"
gzip -dc pairs.gz | "$d/rank" | diff - metrics.csv
c++ -std=c++20 -O2 ../../../../tests/replay.cpp -o "$d/replay"
{ gzip -dc pairs.gz | grep "^b4 "; gzip -dc late.gz; } | "$d/rank" waves | diff - waves.csv
gzip -dc pairs.gz late.gz | awk '$7!=0{print $1,$3,$7}' | LC_ALL=C sort >"$d/want"
gzip -dc proofs.tsv.gz late.tsv.gz | while IFS=$'\t' read -r arm key fen tree;do
  echo "$tree" >"$d/one.json"
  result=$("$d/replay" "$fen" "$d/one.json")
  case "$result" in
    win,*) echo "$arm $key 1";;
    loss,*) echo "$arm $key -1";;
    *) exit 1;;
  esac
done | LC_ALL=C sort >"$d/got"
diff "$d/want" "$d/got"
wc -l <"$d/got"
