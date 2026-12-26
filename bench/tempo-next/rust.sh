#!/usr/bin/env bash
# Use the same pinned dependencies as the repository's five-man cross-check.
set -euo pipefail
out=$1
base=${BASE:-bench}
cargo build --locked --release --manifest-path "$base/cross-check/Cargo.toml" \
    --bin check-five --target-dir "$out/target"
libs="$out/target/release/deps"
shakmaty=("$libs"/libshakmaty-*.rlib)
syzygy=("$libs"/libshakmaty_syzygy-*.rlib)
for bin in oracle lines; do
  rustc --edition 2024 -O -L dependency="$libs" --extern shakmaty="${shakmaty[0]}" \
    --extern shakmaty_syzygy="${syzygy[0]}" "$base/tempo-next/$bin.rs" -o "$out/$bin"
done
