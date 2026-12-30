#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 ]] || { echo 'usage: build.sh NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../..")
mkdir "$1";cd "$1"
cc=("${CXX:-g++}" -march=native -O3 -DNDEBUG -Wall -Wextra -std=c++23 -I"$repo")
"${cc[@]}" "$d/test.cpp" -o unit
./unit
"${cc[@]}" "$d/verify.cpp" -o verify-dag-bits
"${cc[@]}" -DFORWARD_WHITE "$d/verify.cpp" -o verifybits
