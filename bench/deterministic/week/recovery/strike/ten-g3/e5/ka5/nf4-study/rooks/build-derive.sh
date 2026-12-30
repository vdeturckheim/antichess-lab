#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
pilot=$(realpath "${1:?path to built pilot}")
out=${2:?output executable}
week=${WEEK_SOURCE:-$(cd "$d/../../../../../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
g++ -std=c++23 -O3 -march=native -I"$pilot/white" -I"$repo" -I"$repo/bench/hard-search" \
    -I"$week/bridge" "$d/deriveall.cpp" "$pilot/cargo/release/libleaf_guide.a" \
    -ldl -lpthread -lm -o "$out"
