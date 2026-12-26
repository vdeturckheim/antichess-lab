#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
src=$(cd "$(dirname "$0")" && pwd)
c++ -std=c++23 -O3 "$src/study.cpp" -o study
sha256sum -c "$src/SHA256SUMS" >&2
{
  for m in 09 10 11; do
    echo "@month 2026-$m"
    zstdcat "lichess_db_antichess_rated_2026-$m.pgn.zst"
    echo
  done
} | ./study
