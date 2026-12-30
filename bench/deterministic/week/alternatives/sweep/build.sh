#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
"${CXX:-g++}" -std=c++23 -O3 -DNDEBUG -I"$d/../../../../.." "$d/fold.cpp" -o "$1"
