#!/usr/bin/env bash
# Use the dependencies pinned by the repository's Syzygy cross-check.
set -euo pipefail
src=bench/endgame-study/tempo
oracle=${1:-build/cross-check/tables}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cargo build --locked --release --manifest-path bench/cross-check/Cargo.toml \
    --bin check-five --target-dir "$tmp/rust"
libs="$tmp/rust/release/deps"
shakmaty=("$libs"/libshakmaty-*.rlib)
syzygy=("$libs"/libshakmaty_syzygy-*.rlib)
rustc --edition 2024 -O -L dependency="$libs" --extern shakmaty="${shakmaty[0]}" \
    --extern shakmaty_syzygy="${syzygy[0]}" "$src/syzygy.rs" -o "$tmp/compare"
"${CXX:-c++}" -O3 -std=c++20 "$src/switch.cpp" -o "$tmp/switch"
"$tmp/switch" "$tmp" | diff - "$src/switches.csv"
"$tmp/compare" "$oracle" "$tmp" | diff - "$src/syzygy.csv"
