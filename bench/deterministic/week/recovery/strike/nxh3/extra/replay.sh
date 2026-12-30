#!/usr/bin/env bash
# Replay the standard policy. An optional second argument names the
# proposal executable built by ../replay.sh with --regenerate.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 || $# == 2 ]] || { echo "usage: replay.sh NEW_DIRECTORY [PROPOSE_BINARY]" >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
repo=${F3_REPO:-$(realpath "$d/../../../../../../..")}
f3=${NXH3_F3:-$(realpath "$d/../../f3")}
key=$(cat "$d/../root")c8d7h3f2d7b5
[[ ${#key} == 161 ]]
if [[ $# == 2 ]];then propose=$(realpath "$2");fi
mkdir -- "$1"
cd "$1"
zstd -qdc "$d/bd7b5.zst" >policy
for verifier in mail bits;do
    c++ -O3 -std=c++23 -I"$repo" "$f3/white-$verifier.cpp" -o "$verifier"
    "./$verifier" "$key" <policy |cmp - "$d/bd7b5.stats"
done
cat "$d/bd7b5.stats"
if [[ $# == 2 ]];then
    : "${WDL:?Set WDL to the local antichess WDL directories}"
    zstd -qdc "$d/bd7b5.keys.zst" >seeds
    "$propose" "$key" seeds 9000000 15 /dev/null |cmp - policy
fi
