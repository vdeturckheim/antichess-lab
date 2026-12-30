#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
jobs=$(realpath "$1")
mkdir -- "$2"
cd "$2"
cp "$jobs/profile.inc" .
cp "$week/shortcut/split.cpp" .
patch --batch -p0 <"$d/split.patch"
"${CXX:-g++}" -O3 -std=c++23 -I"$repo" -I"$repo/bench/hard-search" -I. split.cpp -o split
