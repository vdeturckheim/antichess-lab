#!/usr/bin/env bash
set -euo pipefail
[[ $# -le 1 ]] || { echo "usage: test.sh [PILOT_BUILD]" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
out=$(mktemp -d)
trap 'rm -rf "$out"' EXIT
args=()
if [[ $# == 1 ]]; then
    : "${WDL:?set WDL to the colon-separated antichess table directories}"
    args=(-DCHECK_WDL "$1/cargo/release/libleaf_guide.a" -ldl -pthread)
fi
"${CXX:-g++}" -std=c++23 -march=native -O3 -I"$repo" -I"$week/bridge" \
   "$here/check.cpp" "${args[@]}" -o "$out/check"
"$out/check"
