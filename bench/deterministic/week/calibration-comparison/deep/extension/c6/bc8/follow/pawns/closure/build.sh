#!/usr/bin/env bash
set -euo pipefail
[[ $# == 1 ]] || { echo 'usage: build.sh NEW_DIR' >&2;exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../../../../.." && pwd)}
repo=$(cd "$week/../../.."&&pwd)
mkdir "$1"
cc=("${CXX:-g++}" -O3 -std=c++23 -I"$repo" -I"$repo/bench/hard-search")
"${cc[@]}" "$here/connect.cpp" -o "$1/connect"
"${cc[@]}" -DUSE_BITS "$here/connect.cpp" -o "$1/connectbits"
