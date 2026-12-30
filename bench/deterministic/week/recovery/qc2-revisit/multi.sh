#!/usr/bin/env bash
# Build batch wrappers from the exact two generated verifier libraries.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
white=$(realpath "$1")
week=$(realpath "$2")
repo=$(realpath "$week/../../..")
for v in verify verifybits; do
    awk '/^int main\(/{seen++;exit} {print} END{if(seen!=1)exit 1}' "$white/$v.cpp" >"$v.inc"
    cfg=()
    if [[ $v == verifybits ]];then cfg=(-DBITS);fi
    "${CXX:-c++}" -O3 -std=c++23 -iquote "$PWD" -I"$white" -I"$repo" \
        -I"$repo/bench/hard-search" -I"$week/bridge" "${cfg[@]}" "$d/shared.cpp" -o "multi-$v"
done
