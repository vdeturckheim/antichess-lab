#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo "usage: build.sh PILOT_BUILD NEW_BINARY" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
bin=$(realpath "$1")
p=$week/recovery/strike/ten-g3/pilot
test ! -e "$2"
tmp=$(mktemp -d)
trap 'rm -f "$tmp/pilot-source.inc"; rmdir "$tmp"' EXIT
sed 's/^int main(/int originalPilot(/' "$p/pilot.cpp" >"$tmp/pilot-source.inc"
"${CXX:-g++}" -O3 -march=native -std=c++23 -DDFPN_WDL -I"$tmp" -I"$bin" -I"$repo" -I"$p" \
  -I"$repo/bench/hard-search" -I"$week/bridge" -I"$week/recovery/forcing/guide" \
  "$d/frontier.cpp" "$bin/cargo/release/libleaf_guide.a" -ldl -pthread -o "$2"
