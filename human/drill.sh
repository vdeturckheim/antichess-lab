#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
case ${1:-d4} in
  d4) i=2;; e4) i=1;; d3) i=3;;
  *) echo "Choose d4, e4 or d3" >&2;exit 2;;
esac
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
gzip -dc "human/proofs/${1:-d4}.json.gz" >"$d/proof"
c++ -O3 -std=c++23 human/study.cpp -o "$d/study"
DRILL=1 "$d/study" "$(sed -n "${i}p" tests/openings.fen)" "$d/proof"
