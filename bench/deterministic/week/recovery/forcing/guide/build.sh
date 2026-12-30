#!/usr/bin/env bash
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$p/../../../../../.." && pwd)
out=$(realpath -m "$1")
mkdir "$out"
cargo build --release --locked -j2 --manifest-path "$repo/bench/cluster/leaf/Cargo.toml" --target-dir "$out/target"
"${CXX:-g++}" -O3 -march=native -std=c++23 -I"$repo" "$p/guide.cpp" \
    "$out/target/release/libleaf_guide.a" -ldl -pthread -o "$out/guide"
