#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
sed '/^#include ".*fen.hpp"/d' ../../tests/replay.cpp >"$d/json.inc"
c++ -std=c++23 -O3 -I"$d" cover.cpp -o "$d/cover"
tar -xzf ../../bench/knight/results/proofs.tar.gz -C "$d"
mkdir -p "$d/streams"
for f in streams/*.cut.xz;do xz -dc "$f" >"$d/${f%.xz}";done
cp plan paths "$d/"
cd "$d"
./cover 2>leaves
sort -u leaves >unique
xz -dc "$OLDPWD/frontier.tsv.xz" | diff - unique
