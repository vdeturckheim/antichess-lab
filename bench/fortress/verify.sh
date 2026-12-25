#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
f=bench/fortress
for name in catalog verify;do
 "${CXX:-c++}" -O3 -std=c++23 "$f/$name.cpp" -o "$d/$name"
done
"$d/catalog" |cmp - "$f/catalog.csv"
"$d/catalog" stacked |cmp - "$f/stacked.csv"
tar -C "$d" -xzf "$f/proofs.tar.gz"
"$d/verify" "$d" <"$d/manifest" | LC_ALL=C sort | cmp - "$f/draws.tsv"
if [[ ${1:-} == --sat ]]; then
 cargo run --manifest-path "$f/audit/Cargo.toml" --release --locked
fi
