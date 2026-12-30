#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: build.sh WEEK_TOOLS NEW_BIN' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../..")
bash "$d/../merge/nf3/next/build.sh" "$1" "$2"
for src in children select; do
    g++ -std=c++23 -O3 -I"$repo" "$d/$src.cpp" -o "$2/$src"
done
