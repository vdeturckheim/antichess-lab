#!/usr/bin/env bash
# Only the archive, native move tool, independent verifier and roots required.
set -euo pipefail
s=bench/hard-search
archive=$s/proofs/${1:-h3}
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
c++ -std=c++23 -O3 "$s/paths.cpp" -o "$d/paths"
c++ -std=c++23 -O3 "$s/check-dag.cpp" -o "$d/check"
fen=$(sed -n 6p tests/harder.fen)
gzip -dc "$archive/choices.uci.gz" >"$d/choices"
start=1
while IFS=, read -r prefix expected;do
  [[ $prefix == prefix ]] && continue
  read -r -a path <<< "$prefix"
  p=$("$d/paths" fen "$fen" "${path[@]}")
  count=$(cut -d, -f4 <<< "$expected")
  end=$((start+count-1))
  sed -n "${start},${end}p;${end}q" "$d/choices" >"$d/proof"
  start=$((end+1))
  result=$("$d/check" "$p" "$d/proof")
  echo "$prefix,$result"
  [[ $result == "$expected" ]]
done <"$archive/verified.csv"

[[ $(wc -l <"$d/choices") == $((start-1)) ]]
