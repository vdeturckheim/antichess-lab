#!/usr/bin/env bash
# Check every minimum or bounded failure against the independent
# square-array implementation. Recheck every emitted witness externally.
set -euo pipefail
s=bench/hard-search
cap=${1:-37}
d=build/relax-$cap
mkdir -p "$d"
c++ -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" "$s/relax.cpp" -o build/hard-relax
{
  awk -F '\t' '{print $1"\t"$3}' "$s/short.tsv"
  cat build/hard-33/input.tsv
} >"$d/input.tsv"
build/hard-relax "$cap" "$d" <"$d/input.tsv" >"$d/results.csv"
test -s "build/hard-$cap/results.csv"
{
  awk -F, 'NR>1{print $1","$3}' "$s/short.csv"
  awk -F, 'NR>1&&$2>0{print $1","$2}' "$s/screen33.csv"
  awk -F, 'NR>1{print $1","$2}' "build/hard-$cap/results.csv"
} |LC_ALL=C sort >"$d/bounds"
awk -F, 'NR>1{print $1","$2}' "$d/results.csv"|LC_ALL=C sort >"$d/check"
diff "$d/bounds" "$d/check"
while IFS=$'\t' read -r key fen;do
  if [[ -s $d/$key.json ]];then
    n=$(awk -F, -v id="$key" '$1==id{print $2}' "$d/check")
    test "$(build/replay "$fen" "$d/$key.json")" = "win,$n"
  fi
done <"$d/input.tsv"
wc -l "$d/check"
