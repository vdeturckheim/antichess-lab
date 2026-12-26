#!/usr/bin/env bash
# Replay all packed DAGs without tables. Check published marginal counts.
set -euo pipefail
export LC_ALL=C
src=bench/tempo-next
data=${1:-$src}
base=${BASE:-bench}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for p in verify audit;do
  "${CXX:-c++}" -std=c++20 -O3 "$src/$p.cpp" -o "$tmp/$p"
done
"$tmp/audit" "$data" "$base/five/results" "$base/endgame-study" | diff - "$data/summary.csv"
tail -n +2 "$data/records.csv" | while IFS=, read -r m kind id size board wd bd;do
  for side in w b;do
    key="$m-$id-$side"
    row=$(grep "^$key," "$data/proofs.csv")
    mode=$(cut -d, -f2 <<<"$row")
    result=$(gzip -dc "$data/proofs/$key.dag.gz" | "$tmp/verify" "$board $side - - 0 1" "$mode")
    test "$result" = "$(cut -d, -f3-7 <<<"$row")"
    echo "$key $mode $result"
  done
done
