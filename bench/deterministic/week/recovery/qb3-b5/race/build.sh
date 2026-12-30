#!/usr/bin/env bash
set -euo pipefail
w=$(realpath "${1:?week binaries}")
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../../..")
test -s "$w/jobs/profile.inc"
c++ -O3 -march=native -std=c++23 -I"$w/jobs" -I"$repo" -I"$repo/bench/hard-search" "$d/screen.cpp" -o "$2"
