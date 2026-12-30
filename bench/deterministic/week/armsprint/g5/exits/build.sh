#!/usr/bin/env bash
# Build against the generated files in a standard ten-g3 pilot directory.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: build.sh PILOT_BIN NEW_DIRECTORY' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
src=$week/recovery/strike/ten-g3/pilot
bin=$(realpath -e "$1")
mkdir -- "$2"
# Reuse the exact search and acyclic extraction machinery, with a batch driver.
awk '
    /^int main\(int argc,/ {cut=1;exit}
    /Compact& search;/ {print; print "    std::ostream& sink;"; fields++;next}
    {outputs+=sub(/std::cout << path/,"sink << path");print}
    END {if(!cut || fields!=1 || outputs!=2) exit 1}
' \
  "$src/pilot.cpp" >"$2/base.inc"
"${CXX:-g++}" -O3 -march=native -std=c++23 -DDFPN_WDL -I"$2" \
  -I"$bin" -I"$repo" -I"$src" -I"$repo/bench/hard-search" \
  -I"$week/bridge" -I"$week/recovery/forcing/guide" "$d/exits.cpp" \
  "$bin/cargo/release/libleaf_guide.a" -ldl -pthread -o "$2/exits"
