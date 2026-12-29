#!/usr/bin/env bash
set -euo pipefail
out=$(realpath -m "${1:?give a build directory}")
mkdir -p "$out"
cd "$(dirname "$0")/../.."
d=bench/deterministic
cc=("${CXX:-c++}" -std=c++23 -I. -O3 -DNDEBUG)
"${cc[@]}" -DHARD_SHORTCUT -DORDER_ROOT bench/hard-search/compact.cpp -o "$out/compact"
"${cc[@]}" "$d/check.cpp" -o "$out/check"
"${cc[@]}" "$d/guide/guide.cpp" -o "$out/guide"
"${cc[@]}" "$d/reuse/graft.cpp" -o "$out/graft"
"${cc[@]}" "$d/combine/combine.cpp" -o "$out/combine"
"${cc[@]}" "$d/frontier.cpp" -o "$out/frontier"
