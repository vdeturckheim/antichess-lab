#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo "usage: replay.sh WEEK_TOOLS WHITE_TOOLS NEW_DIRECTORY" >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
p=$(realpath "$d/../../../recovery/strike/ten-g3/pilot")
repo=$(realpath "$d/../../../../../..")
mkdir "$3"
cd "$3"
g++ -O3 -I"$repo" -std=c++23 "$p/ranks.cpp" -o ranks
mkdir stream
zstd -qdc "$d/moves.zst" >bytes
i=0
exec 8<bytes
while read -r id size key sign nodes states decisions depth;do
  [[ "$sign" == 1 && "$size" =~ ^[0-9]+$ ]]
  i=$((i+1))
  head -c "$size" <&8 | ./ranks decode white "$key" >"stream/$i.dag" 2>>decode
  echo "$i $id" >>ids
done <"$d/proofs.tsv"
test "$(wc -c <bytes)" = "$(awk '{s+=$2} END{print s}' "$d/proofs.tsv")"
exec 8<&-
cut -f3- "$d/proofs.tsv" >expected
# The same decision stream may be used again only if the new history passes both checks.
for bishop in a6 g4;do
  for rook in h7 g2;do
    if [[ $bishop == g4 && $rook == h7 ]];then continue;fi
    while read -r index id;do
      case "$id" in G3*|G5*|Bfree) ;; *) continue;; esac
      i=$((i+1))
      ln "stream/$index.dag" "stream/$i.dag"
      sed -n "${index}p" "$d/proofs.tsv" | cut -f3- | sed "s/c8g4h2h7g4e2h7g7/c8${bishop}h2${rook}${bishop}e2${rook}g7/" >>expected
    done <ids
  done
done
awk '{print $1 "\t1\t0"}' expected >manifest
"$v/verify" stream <manifest >sign
cmp expected sign
"$v/verifybits" stream <manifest | cmp - sign
echo "Both verifiers accepted $i histories"
bash "$d/coverage.sh" "$w" "$(cat "$d/../key")"
cmp "$d/missing" missing
