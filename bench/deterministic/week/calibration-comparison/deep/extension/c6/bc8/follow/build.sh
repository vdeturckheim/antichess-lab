#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: build.sh PILOT_BIN OUTPUT_EXE' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../../.." && pwd)}
repo=$(cd "$week/../../.."&&pwd)
out=$(realpath "$1")
p=$week/recovery/strike/ten-g3/pilot
src=$(mktemp)
trap 'rm -f "$src"' EXIT
awk '/^int main\(/{exit} {print}' "$p/pilot.cpp" >"$src"
"${CXX:-g++}" -O3 -march=native -std=c++23 -DDFPN_WDL -include "$src" \
    -I"$out" -I"$repo" -I"$p" -I"$repo/bench/hard-search" \
    -I"$week/bridge" -I"$week/recovery/forcing/guide" "$here/lower.cpp" \
    "$out/cargo/release/libleaf_guide.a" -ldl -pthread -o "$2"
