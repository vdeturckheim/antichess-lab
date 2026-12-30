#!/usr/bin/env bash
# Build a private extension of the completion CLI. Never edit the pilot.
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: build.sh PILOT_BIN OUTPUT_EXE' >&2;exit 2; }
here=$(cd "$(dirname "$0")"&&pwd)
week=${WEEK_DIR:-$(cd "$here/../../../../../../.."&&pwd)}
repo=$(cd "$week/../../.."&&pwd)
p="$week/recovery/strike/ten-g3/pilot"
out=$(realpath "$1")
src=$(mktemp --suffix=.cpp)
trap 'rm -f "$src"' EXIT
awk '
    /require\(inserted \|\| uci\(entry->second\)==text\);/ {
        print; print "#include \"lookahead.inc\""; ++found; next
    }
    {print}
    END{if(found!=1)exit 1}' "$p/finish.cpp" >"$src"
"${CXX:-g++}" -O3 -march=native -std=c++23 -I"$here" -I"$out" -I"$repo" -I"$p" \
    -I"$repo/bench/hard-search" -I"$week/bridge" -I"$week/recovery/forcing/guide" \
    "$src" "$out/cargo/release/libleaf_guide.a" -ldl -pthread -o "$2"
