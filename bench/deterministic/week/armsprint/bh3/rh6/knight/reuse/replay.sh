#!/usr/bin/env bash
# Inspect the target proofs offline, with no WDL, DTZ or donor policy required.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../../../../..")
v=$(realpath "$1")
mkdir "$2"
cd "$2"
before=$(cat "$d/../../base")a8c8b1a3e8d7c6d7a7a6
key=${before}d7c8n
printf '%s\t1\n' "$key" >manifest
"${CXX:-g++}" -O3 -std=c++23 -I"$repo" "$repo/bench/deterministic/week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
mkdir cold warm
# First choice in the source is White's knight promotion. Start just after it.
zstd -qdc "$d/../b1a3.zst" |./ranks decode white "$before" >parent
test "$(head -1 parent)" = d7c8n
tail -n +2 parent >cold/1.dag
zstd -qdc --patch-from=cold/1.dag "$d/warm.patch.zst" >warm/1.dag
awk -f "$d/summary.awk" "$d/results" |cmp - "$d/times.tsv"
for mode in cold warm; do
   sha256sum <"$mode/1.dag" |cmp - <(awk -v m="$mode" '$2==m{print $20"  -";exit}' "$d/results")
   "$v/verify" "$mode" <manifest >"$mode.array"
   "$v/verifybits" "$mode" <manifest >"$mode.bits"
   cmp "$mode.array" "$mode.bits"
   cmp "$mode.array" "$d/$mode.sign"
done
echo 'Both policies establish a White win from the same post-promotion history.'
