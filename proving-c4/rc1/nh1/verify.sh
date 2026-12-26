#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
# These three verifiers check every strategy that the prefix connects.
bash ../verify.sh >"$tmp/parent"
bash ../promotions/kings/verify.sh
bash ../g4/verify.sh
"${CXX:-c++}" -std=c++23 -O3 check.cpp -o "$tmp/check"
for key in e4g5 e4g6; do
  xz -dc "$key.dag.xz" >"$tmp/$key.dag"
done
"$tmp/check" "$tmp" | tee "$tmp/replay"
diff -u replay.csv "$tmp/replay"
