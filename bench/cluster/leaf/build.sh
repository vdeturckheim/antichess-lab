#!/usr/bin/env bash
# From the repository root, with a standalone working directory for outputs.
set -euo pipefail
p=bench/cluster/leaf
out=$1
mkdir -p "$out"
cargo build --locked --release --manifest-path "$p/Cargo.toml" --target-dir "$out/target"
flags=(-std=c++20 -O3 -march=native -I.)
g++ "${flags[@]}" "$p/select.cpp" -o "$out/select-leaf"
for name in solve seal;do
    g++ "${flags[@]}" -fopenmp "$p/$name.cpp" "$out/target/release/libleaf_guide.a" \
        -ldl -lpthread -lm -o "$out/$name"
done
