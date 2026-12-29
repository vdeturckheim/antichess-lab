#!/usr/bin/env bash
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$p/../../../../.." && pwd)
b=$(realpath -m "$1")
bash "$p/../../cpu/relative.sh" "$b"
"${CXX:-g++}" -O3 -std=c++23 -pthread -I"$b" -I"$repo" -I"$repo/bench/hard-search" \
    -DHARD_SHORTCUT -DORDER_ROOT "$p/batch.cpp" -o "$b/batch"
