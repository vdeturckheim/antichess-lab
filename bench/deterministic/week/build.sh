#!/usr/bin/env bash
set -euo pipefail
d=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$d/../../.." && pwd)
out=$(realpath -m "$1")
mkdir -p "$out"
cc=("${CXX:-g++}" -std=c++23 -O3 -DNDEBUG -march=native -I"$repo")
if [[ -n ${SQLITE_INCLUDE:-} ]];then cc+=(-I"$SQLITE_INCLUDE");fi
for name in tree book settle;do
    "${cc[@]}" "$d/$name.cpp" -l:libsqlite3.so.0 -lzstd -o "$out/$name"
done
"${cc[@]}" "$d/recovery/relay/relay.cpp" -l:libsqlite3.so.0 -lzstd -o "$out/relay"
"${cc[@]}" "$d/gpu/scout.cpp" -o "$out/scout"
"${cc[@]}" "$d/shortcut/bits.cpp" -o "$out/bits"
"${cc[@]}" "$d/../check.cpp" -o "$out/check"
"${cc[@]}" "$d/../combine/combine.cpp" -o "$out/combine"
"${cc[@]}" "$d/../experiments/planner/harvest.cpp" -o "$out/harvest"
"${cc[@]}" "$d/../reuse/graft.cpp" -o "$out/graft"
"${cc[@]}" "$d/monitor/monitor.cpp" -o "$out/monitor"
bash "$d/shortcut/build.sh" "$out/jobs"
"${cc[@]}" -I"$repo/bench/hard-search" -I"$out/jobs" "$d/repair.cpp" -l:libsqlite3.so.0 -lzstd -o "$out/repair"
"${cc[@]}" "$d/canonical.cpp" -o "$out/canonical"
"${cc[@]}" "$d/final/assemble.cpp" -o "$out/assemble"
"${cc[@]}" "$repo/bench/frontier/expand.cpp" -o "$out/expand"
"${cc[@]}" -I"$repo/bench/hard-search" -I"$out/jobs" "$d/reply/survey.cpp" -l:libsqlite3.so.0 -lzstd -o "$out/survey"

"${cc[@]}" "$d/routes/routes.cpp" -l:libsqlite3.so.0 -lzstd -o "$out/routes"
"${cc[@]}" "$d/routes/link.cpp" -l:libsqlite3.so.0 -lzstd -o "$out/link"
"${cc[@]}" "$d/singles/enumerate.cpp" -l:libsqlite3.so.0 -lzstd -o "$out/enumerate"
"${cc[@]}" "$d/singles/edges.cpp" -o "$out/edges"
"${cc[@]}" "$d/singles/transplant.cpp" -o "$out/transplant"
"${cc[@]}" "$d/bridge/pack.cpp" -l:libsqlite3.so.0 -lzstd -o "$out/pack"
"${cc[@]}" "$d/bridge/verify.cpp" -o "$out/verify-dag"
"${cc[@]}" "$d/bridge/verifybits.cpp" -o "$out/verify-dag-bits"
"${cc[@]}" "$d/bridge/join.cpp" -o "$out/join"
