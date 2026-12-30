#!/usr/bin/env bash
# Verify both independent graph proofs plus every earlier small tree.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: audit.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$d/../nc3/replay.sh" "$w" nc3 >nc3.tsv
bash "$d/replay.sh" "$w" bb5 >bb5.tsv
zstd -qdc "$d/siblings.zst" >trees
"$w/check" <trees >checks
"$w/bits" <trees |cmp - checks
cmp checks "$d/siblings.tsv"
key=$(cut -f1 bb5.tsv)
[[ ${key: -4} == a6b5 ]]
base=${key%a6b5}
echo "$base" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
awk '$2!=1{exit 1}{print $1}END{if(NR!=17)exit 1}' checks nc3.tsv bb5.tsv >won
printf '%s\n' "${base}b1a3" "${base}g1h3" >open
cat won open |sort |cmp - legal
echo '17/19'
cat open
touch VERIFIED
