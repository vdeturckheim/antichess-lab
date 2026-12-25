#!/usr/bin/env bash
# Run from repository root. For x86 set ARCH_FLAGS=-march=native.
set -euo pipefail
mkdir -p build/runs
compiler=${CXX:-c++}
for name in compact paths inventory; do
  "$compiler" -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" bench/hard-search/$name.cpp -o "build/$name"
done
"$compiler" -std=c++23 -O3 tests/replay.cpp -o build/replay
"$compiler" -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" bench/hard-search/import.cpp -o build/import
"$compiler" -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" -DHARD_SEED bench/hard-search/compact.cpp -o build/graft
"$compiler" -std=c++23 -O3 "${ARCH_FLAGS:--mcpu=native}" -DHARD_SEED -DHARD_SHORTCUT bench/hard-search/compact.cpp -o build/graft-repair
