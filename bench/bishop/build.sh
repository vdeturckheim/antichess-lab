#!/usr/bin/env bash
# Create an isolated White stream solver and independent verifier.
set -euo pipefail
source bench/bishop/common
mkdir -p "$d"
sed -e 's@source bench/swiss-white/common@source bench/bishop/common@' \
    -e 's@build/hunt@build/bishop@g' -e '/^sed -n .*sw20/d' \
    bench/swiss-white/white-dag.sh > "$d/prepare"
sed 's@build/hunt@build/bishop@g;s@build/paths@build/bishop/paths@g' bench/openhunt/wave.sh >"$d/native-wave"
sed -i '/^source /a wave=build/bishop/native-wave' "$d/prepare"
bash "$d/prepare" "${1:-}"
c++ -std=c++23 -O3 bench/hard-search/paths.cpp -o "$d/paths"
c++ -std=c++23 -O3 -I"$d" bench/swiss-white/join.cpp -o "$d/join"
