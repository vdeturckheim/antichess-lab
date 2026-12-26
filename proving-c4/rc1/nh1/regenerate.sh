#!/usr/bin/env bash
# Attempt discovery. Check the new strategy independently before adopting it.
set -euo pipefail
cd "$(dirname "$0")"
case "$1" in e4g5|e4g6) label=$1;; *) exit 2;; esac
source_dir=$(cd ../promotions/kings && pwd)
base=$(pwd)
tables=$(cd "${TABLES:?set TABLES to your antichess table directory}" && pwd)
out=$(mktemp -d)
echo "Intermediate files in $out"
cd "$out"
ln -s "$tables" tables
cp "$source_dir"/{Cargo.toml,Cargo.lock} .
cp "$source_dir/extract.rs" extract.rs
cargo build --release --locked
cp target/release/king-extract bounded
sed 's/19100000/36000000/' "$source_dir/extract.rs" >extract.rs
cargo build --release --locked
"${CXX:-c++}" -std=c++23 -O3 "$source_dir/reduce.cpp" -o reduce
while IFS=$'\t' read -r id fen; do
  if [[ $id == 1 ]]; then
    # A bounded traversal supplies positions. The reducer never assumes
    # that unvisited moves are losing.
    if ! "$out/bounded" "$fen" >1.raw 2>1.log; then
      grep -q 'seen.len()' 1.log || { tail 1.log; exit 1; }
    fi
  else
    target/release/king-extract "$fen" >"$id.raw" 2>"$id.log"
  fi
done <"$base/$label.tsv"
./reduce height --prefix-group <"$base/$label.tsv"
test -s 1.reduced
xz -T2 -5c 1.reduced >"$label.dag.xz"
# Replay the new root in place of the published one and keep its own stats.
"${CXX:-c++}" -std=c++23 -O3 "$base/check.cpp" -o check
for key in e4g5 e4g6; do
  if [[ $key == "$label" ]]; then
    ln -s 1.reduced "$key.dag"
  else
    xz -dc "$base/$key.dag.xz" >"$key.dag"
  fi
done
cd "$base"
"$out/check" "$out"
