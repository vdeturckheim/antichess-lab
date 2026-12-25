#!/usr/bin/env bash
# From the repository root after build.sh. Check key, FEN and strategy independently.
set -euo pipefail
mode=${1:-refute}
[[ $mode == refute || $mode == counter ]]
study=bench/hard-search
temp=$(mktemp -d)
trap 'rm -rf "$temp"' EXIT
tar -xzf "$study/$mode.tar.gz" -C "$temp"
n=0
while IFS=, read -r id index moves fen outcome nodes rest;do
  case "$outcome" in
    win|loss)
      source=$(sed -n "${index}p" tests/harder.fen)
      read -r -a path <<< "$moves"
      case "$index" in
       5) first=b2b4;;
       6) first=h2h3;;
       7) first=c2c3;;
       *) exit 1;;
      esac
      [[ $id == "$first${moves// /}" ]]
      [[ $(build/paths fen "$source" "${path[@]}") == "$fen" ]]
      diff <(echo "$outcome,$nodes") <(build/replay "$fen" "$temp/$id.json")
      ((++n));;
  esac
done <"$study/$mode.csv"
[[ $n == $(find "$temp" -name '*.json' |wc -l |tr -d ' ') ]]
echo "Verified $n strategies"
