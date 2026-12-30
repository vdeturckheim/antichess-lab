#!/usr/bin/env bash
# Build the Black DAG extractor with the optional WDL search cutoff.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$p/../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
w=$(realpath "$1")
out=$(realpath -m "$2")
mkdir "$out"
bash "$week/alternatives/d5/build.sh" "$w/jobs" "$out/shared"
if [[ -z ${GUIDE_LIB:-} ]]; then
    cargo build --release --locked -j2 --manifest-path "$repo/bench/cluster/leaf/Cargo.toml" --target-dir "$out/target"
    GUIDE_LIB=$out/target/release/libleaf_guide.a
fi
"${CXX:-g++}" -std=c++23 -O3 -DNDEBUG -march=native -DDFPN_WDL \
    -I"$repo" -I"$repo/bench/hard-search" -I"$week/bridge" -I"$out/shared" \
    "$p/rank.cpp" "$GUIDE_LIB" -ldl -pthread -o "$out/rank"
