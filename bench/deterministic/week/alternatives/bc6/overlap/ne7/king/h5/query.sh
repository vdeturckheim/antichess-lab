#!/usr/bin/env bash
# Optional table lookup. This uses the same Rust implementation as the pilot.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: query.sh PILOT_BUILD_DIRECTORY AUDIT_DIRECTORY' >&2; exit 2; }
: "${WDL:?Set WDL to colon-separated antichess table directories}"
d=$(cd "$(dirname "$0")" && pwd)
"${CXX:-g++}" -O2 -std=c++23 "$d/probe.cpp" "$1/cargo/release/libleaf_guide.a" \
    -ldl -pthread -o "$2/reprobe"
"$2/reprobe" <"$2/leaves" >"$2/readings"
zstd -qdc "$d/wdl.zst" | cmp - "$2/readings"
echo "All $(wc -l <"$2/readings") WDL records match. No certificate is implied."
