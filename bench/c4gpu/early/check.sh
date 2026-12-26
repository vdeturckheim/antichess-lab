#!/usr/bin/env bash
# Independent replay of the archived sample from the supplied root.
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$src/../../.." && pwd)
d=$(mktemp -d)
trap 'rm -rf -- "$d"' EXIT
"${CXX:-c++}" -O2 -std=c++20 "$repo/bench/frontier/expand.cpp" -o "$d/expand"
"${CXX:-c++}" -O2 -std=c++20 "$repo/tests/replay.cpp" -o "$d/replay"
cp "$src"/{root.tsv,seed,prepare.sh} "$d/"
cd "$d"
bash prepare.sh
awk -F'\t' '$1~/^xb8c6b5c6c8d7c6d7....$/ || $1=="xb8c6b5c6c8b7c6b7a8c8"' f1 >parents
[[ $(wc -l <parents) -eq 14 ]]
cut -f1 parents | LC_ALL=C sort >keys
cut -f1 "$src/coverage.tsv" | LC_ALL=C sort | cmp - keys
while IFS=$'\t' read -r key sign nodes;do
  fen=$(awk -F'\t' -v k="$key" '$1==k{print $2}' parents)
  if [[ $sign == 0 ]];then echo "$key unknown";continue;fi
  [[ $sign == 1 && $nodes -gt 0 ]]
  gzip -dc "$src/proofs/$key.json.gz" >proof.json
  result=$(./replay "$fen" proof.json)
  [[ "$result" == "win,$nodes" ]]
  echo "$key $result"
done <"$src/coverage.tsv"
