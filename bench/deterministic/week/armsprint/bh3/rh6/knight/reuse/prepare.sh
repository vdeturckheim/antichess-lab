#!/usr/bin/env bash
# Reconstruct fixed benchmark inputs from two previously published strategy sets.
# The comparison itself consumes an uncompressed, verified donor stream.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: prepare.sh WHITE_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
repo=$(realpath "$d/../../../../../../../..")
v=$(realpath "$1")
mkdir "$2"
cd "$2"
target=$(cat "$d/../../base")a8c8b1a3e8d7c6d7a7a6d7c8n
source=$(awk 'NR==1{print substr($1,1,109)}' "$d/../../../residual")e8d7c6d7a7a6d7c8n
printf '%s\n' "$target" >target
printf '%s\n' "$source" >donor
zstd -qdc "$d/../plans.zst" |awk -v k="$target" 'index($1,k)==1' >plan
test "$(wc -l <plan)" == 896
sha256sum <plan |cmp - "$d/plan.sha"
mkdir src
"${CXX:-g++}" -O3 -std=c++23 -I"$repo" "$repo/bench/deterministic/week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
zstd -qdc "$d/../../../king/wins/a7a6d7c8n.zst" |./ranks decode white "$source" >src/1.dag
sha256sum <src/1.dag |cmp - "$d/donor.sha"
printf '%s\t1\n' "$source" >manifest
"$v/verify" src <manifest >signed
"$v/verifybits" src <manifest |cmp - signed
cmp "$d/donor.sign" signed
