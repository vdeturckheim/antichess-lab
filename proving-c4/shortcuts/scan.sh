#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
mkdir "$d/streams"
for f in ../e4win/streams/*.xz;do xz -dc "$f" >"$d/streams/$(basename "$f" .xz)";done
c++ -O3 -std=c++23 scan.cpp -o "$d/scan"
cd "$d"
./scan "${1:-5}" 2>leaves
