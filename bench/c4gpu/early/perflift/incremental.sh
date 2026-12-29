#!/usr/bin/env bash
# Build once. Each hot session owns exactly one worker and one output directory.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$p/../../../.." && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
patch -s -o "$tmp/resident.cpp" "$p/lift-fast.cpp" "$p/resident.patch"
patch -s -o "$tmp/incremental.cpp" "$tmp/resident.cpp" "$p/incremental.patch"
flags=()
if [[ ${HOT:-0} == 1 ]];then
    patch -s "$tmp/incremental.cpp" "$p/hot.patch"
    flags+=(-DREUSE_PREFIX)
fi
g++ "${flags[@]}" -std=c++20 -O3 -mcpu=native -fopenmp -I"$repo" -I"$p/.." -DLIFT_MEMO -DLIFT_MAPPED "$tmp/incremental.cpp" -l:libcrypto.so.3 -o "$1"
