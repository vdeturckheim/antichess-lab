#!/usr/bin/env bash
# Compile the experiment and its two independent validators.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../.." && pwd)}
out=$(realpath -m "$1")
mkdir -p "$out"
jobs=${JOBS_DIR:-$out/jobs}
if [[ ! -f $jobs/profile.inc ]];then
    mkdir -p "$(dirname "$jobs")"
    bash "$repo/bench/deterministic/week/shortcut/build.sh" "$jobs"
fi
cc=("${CXX:-g++}" -std=c++23 -O3 -DNDEBUG -march=native -I"$repo")
if [[ -n ${SQLITE_INCLUDE:-} ]];then cc+=(-I"$SQLITE_INCLUDE");fi
for f in cross lift;do
    "${cc[@]}" "$p/$f.cpp" -l:libsqlite3.so.0 -lzstd -o "$out/$f"
done
"${cc[@]}" -I"$repo/bench/hard-search" -I"$jobs" "$p/finish.cpp" -o "$out/finish"
"${cc[@]}" "$repo/bench/deterministic/week/book.cpp" -l:libsqlite3.so.0 -lzstd -o "$out/book"
for f in check bits;do
    if [[ ! "$jobs/$f" -ef "$out/$f" ]];then cp "$jobs/$f" "$out/$f";fi
done
