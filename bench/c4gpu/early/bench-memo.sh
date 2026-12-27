#!/usr/bin/env bash
# Arguments: old lift executable, frozen input directory with trees/, seed and all.tsv.
set -euo pipefail
old=$(realpath "$1")
src=$(realpath "$2")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cp -r "$src"/{trees,seed,all.tsv} "$tmp/"
g++ -std=c++20 -O3 -mcpu=native -I. -DLIFT_MEMO bench/c4gpu/early/lift.cpp -l:libcrypto.so.3 -o "$tmp/fast"
cd "$tmp"
run() {
  /usr/bin/time -f "$1 %e %M" "$2" trees joined seed <all.tsv
}
run baseline "$old"
mv joined reference
run cold ./fast
diff -qr --exclude=lift.memo reference joined
for number in 1 2 3; do
  run "warm-$number" ./fast
  diff -qr --exclude=lift.memo reference joined
  run "baseline-$number" "$old"
  diff -qr --exclude=lift.memo reference joined
done
