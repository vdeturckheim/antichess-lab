#!/usr/bin/env bash
# Build an optional table-guided CPU variant alongside the normal tools.
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$p/../../../.." && pwd)
out=$(realpath "$1")
[[ -f $out/jobs/profile.inc ]]
if [[ -z ${GUIDE_LIB:-} ]];then
    cargo build --release --locked -j2 --manifest-path "$repo/bench/cluster/leaf/Cargo.toml" --target-dir "$out/target"
    GUIDE_LIB=$out/target/release/libleaf_guide.a
fi
cc=("${CXX:-g++}" -O3 -DNDEBUG -std=c++23 -march=native -DDFPN_WDL -I"$p" -I"$repo" -I"$repo/bench/hard-search" -I"$out/jobs")
if [[ -n ${SQLITE_INCLUDE:-} ]];then cc+=(-I"$SQLITE_INCLUDE");fi
for f in repair reply/survey;do
    "${cc[@]}" "$p/../$f.cpp" "$GUIDE_LIB" -l:libsqlite3.so.0 -lzstd -ldl -pthread -o "$out/${f##*/}-wdl"
done
"${cc[@]}" "$p/reset.cpp" "$GUIDE_LIB" -ldl -pthread -o "$out/reset"
