#!/usr/bin/env bash
# Verify every compact proof in this directory, without a search build.
set -euo pipefail
s=bench/hard-search
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
c++ -std=c++23 -O3 "$s/paths.cpp" -o "$work/paths"
c++ -std=c++23 -O3 "$s/check-dag.cpp" -o "$work/check"
echo 'file,outcome,expanded,states,black_choices,height,max_quiet'
for file in "$s"/proofs/b4-*.dag.gz;do
  name=${file##*/}
  key=${name#b4-}
  key=${key%.dag.gz}
  case "$key" in
    stagegraph[12])
      read -r row line < <(sed -n "${key#stagegraph}p" "$s/dag-stress.lines")
      read -r -a path <<<"$line";;
    whole) row=5;path=();;
    *) row=5;path=(c7c5 b4c5 a7a5 c5c6 b8c6 "$key");;
  esac
  fen=$("$work/paths" fen "$(sed -n "${row}p" tests/harder.fen)" "${path[@]}")
  gzip -dc "$file" >"$work/input"
  printf '%s,' "$name"
  "$work/check" "$fen" "$work/input"
done
