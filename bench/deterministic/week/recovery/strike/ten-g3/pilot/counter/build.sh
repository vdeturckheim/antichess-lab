#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: build.sh PILOT_BUILD NEW_BINARY' >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../../../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
bin=$(realpath "$1")
test ! -e "$2"
"${CXX:-g++}" -O3 -march=native -std=c++23 -DDFPN_WDL -I"$bin" -I"$repo" -I"$d/.." \
    -I"$repo/bench/hard-search" -I"$week/bridge" -I"$week/recovery/forcing/guide" \
    "$d/counter.cpp" "$bin/cargo/release/libleaf_guide.a" -ldl -pthread -o "$2"
