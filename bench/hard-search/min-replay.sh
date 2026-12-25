#!/usr/bin/env bash
# Validate each published minimum witness from the position determined
# by its concatenated UCI key. No external data needed.
set -euo pipefail
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
s=bench/hard-search
tar -xzf "$s/short.tar.gz" -C "$d"
tar -xzf "$s/screen33.tar.gz" -C "$d"
tar -xzf "$s/screen55.tar.gz" -C "$d"
tar -xzf "$s/screen64.tar.gz" -C "$d"
{
  awk -F, 'NR>1{print $1,$3}' "$s/short.csv"
  awk -F, 'FNR>1 && $2>0 {print $1,$2}' "$s/screen33.csv" "$s/screen55.csv"
  awk -F, 'FNR>1 && $2>55 {print $1,$2}' "$s/screen64.csv"
} >"$d/list"
n=0
while read -r key count;do
  case ${key:0:4} in
    b2b4) index=5;;
    h2h3) index=6;;
    c2c3) index=7;;
    *) exit 1;;
  esac
  root=$(sed -n "${index}p" tests/harder.fen)
  prefix=()
  for ((k=4;k<${#key};k+=4));do prefix+=("${key:k:4}");done
  fen=$(build/paths fen "$root" "${prefix[@]}")
  test "$(build/replay "$fen" "$d/$key.json")" = "win,$count"
  ((++n))
done <"$d/list"
[[ $(find "$d" -name '*.json'|wc -l |tr -d ' ') == "$n" ]]
echo "Verified $n minimum strategies"
