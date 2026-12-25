#!/usr/bin/env bash
set -euo pipefail
s=bench/hard-search
c++ -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" "$s/fuse.cpp" -o build/contest/fuse
key=${1:-fused}
gzip -dc "$s/joins/seed-$key.plan.gz" |build/contest/fuse "$(sed -n 5p tests/harder.fen)" 24 "build/dag-seed-$key.bin"
