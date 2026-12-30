#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo "usage: build.sh PILOT_BUILD OUT_BINARY" >&2; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$here/../../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
p=$week/recovery/strike/ten-g3/pilot
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
sed '/^int main(/,$d' "$p/pilot.cpp" > "$tmp/extract.inc"
g++ -O3 -march=native -std=c++23 -I"$tmp" -I"$1" -I"$repo" -I"$p" -I"$repo/bench/hard-search" -I"$week/bridge" -I"$week/recovery/forcing/guide" -DDFPN_WDL "$here/frontier.cpp" "$1/cargo/release/libleaf_guide.a" -ldl -pthread -o "$2"
