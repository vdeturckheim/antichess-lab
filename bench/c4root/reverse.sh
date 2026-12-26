#!/usr/bin/env bash
# Search from White's side to try to rule out Black replies.
set -euo pipefail
d=build/c4root
mkdir -p "$d"
c++ -O3 -std=c++23 bench/frontier/expand.cpp -o "$d/branch"
export TARGET_COLOR=white MOVE_ORDER=9 CLOSED_BITS=21 BLACK_DEPTH=95 DISCOUNT=1 REPACK=1
case "$1" in
  queen)
    grep '^c2c4b7b5c4b5d7d6d1a4' bench/c4root/d6.tsv|"$d/branch" >"$d/Qa4"
    COMPACT=$d/shared bash bench/frontier/deep.sh c4reverse 66000000 5 6 1 "$d/Qa4";;
  rest)
    awk '$1 !~ /(d1a4|f2f3)$/' bench/c4root/d6.tsv|"$d/branch" >"$d/rest"
    wc -l "$d/rest"
    COMPACT=$d/attack bash bench/frontier/deep.sh c4rest 66000000 12 6 1 "$d/rest";;
  *) exit 1;;
esac
