#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_TOOLS NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir -- "$2"
cd "$2"
k=$(grep 'a5c7$' "$d/../open")
zstd -qdc "$d/trees.zst" >trees
"$w/check" <trees >signs
"$w/bits" <trees |cmp - signs
awk '$2!=1{exit 1}END{if(NR!=105)exit 1}' signs
mkdir pilot
zstd -qdc "$d/win.zst" >pilot/1.dag
"$w/verify-dag" pilot <"$d/expected" |cmp - "$d/actual"
"$w/verify-dag-bits" pilot <"$d/expected" |cmp - "$d/actual"
"$w/join" "$k" "$d/paths" trees partial "$d/expected" pilot >gaps
awk '$2!="missing"{exit 1}{print $1}' gaps |cmp - "$d/open"
[[ ! -f partial/1.dag ]]
echo "${k}d5d4c7f7e8f7" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
cut -f1 "$d/manifest" |sort |cmp - legal
cut -f1 "$d/manifest" |"$w/join" --forest "$k" "$d/paths" trees forest "$d/expected" pilot >manifest
cmp manifest "$d/manifest"
"$w/verify-dag" forest <manifest |cmp - "$d/verified"
"$w/verify-dag-bits" forest <manifest |cmp - "$d/verified"
awk '$2{n++}END{print n,NR;if(n!=10 || NR!=17)exit 1}' manifest
