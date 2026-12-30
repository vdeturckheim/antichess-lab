#!/usr/bin/env bash
# Adapt the existing White splitter. No search or verifier source is modified.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: frontier-build.sh PILOT_BIN NEW_BINARY' >&2;exit 2; }
week=$(realpath "$(dirname "$0")/../../..")
repo=$(realpath "$week/../../..")
p=$week/recovery/strike/ten-g3/pilot
bin=$(realpath "$1")
test ! -e "$2"
tmp=$(mktemp -d)
trap 'rm -f "$tmp/black.cpp" "$tmp/pilot-source.inc";rmdir "$tmp"' EXIT
sed 's/^int main(/int originalPilot(/' "$p/pilot.cpp" >"$tmp/pilot-source.inc"
sed 's/root.turn!=0/root.turn!=1/;s/expected White/expected Black/;s/s.target=0/s.target=1/'    "$week/routes/shallow/bishop/knight/frontier.cpp" >"$tmp/black.cpp"
grep -q 's.target=1' "$tmp/black.cpp"
"${CXX:-g++}" -O3 -march=native -std=c++23 -DDFPN_WDL -I"$tmp" -I"$bin" -I"$repo" -I"$p" \
   -I"$repo/bench/hard-search" -I"$week/bridge" -I"$week/recovery/forcing/guide" \
   "$tmp/black.cpp" "$bin/cargo/release/libleaf_guide.a" -ldl -pthread -o "$2"
