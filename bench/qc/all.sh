#!/usr/bin/env bash
set -euo pipefail
mkdir -p build/frontier
c++ -std=c++23 -O3 tests/replay.cpp -o build/replay
c++ -std=c++23 -O3 bench/frontier/expand.cpp -o build/frontier/expand
c++ -std=c++23 -O3 -DWIDE_DFPN bench/frontier/dag.cpp -o build/frontier/four-wide
for s in run split b5 last pack replay;do bash "bench/qc/$s.sh";done
