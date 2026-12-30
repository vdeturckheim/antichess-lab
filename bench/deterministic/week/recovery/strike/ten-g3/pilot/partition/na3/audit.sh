#!/usr/bin/env bash
# Enumerate all legal White replies and compare the inventory to independent replays.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]||{ echo 'usage: audit.sh WEEK_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/..")
w=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$p/bb5/audit.sh" "$w" previous >earlier
zstd -qdc "$d/win.zst" >1.dag
cut -f1 "$d/result.tsv" |awk '{print $1"\t1"}' >manifest
"$w/verify-dag" . <manifest >sign
"$w/verify-dag-bits" . <manifest |cmp - sign
cmp sign "$d/result.tsv"
awk 'NF!=6||$2!=1{exit 1}END{if(NR!=1)exit 1}' sign
cmp 1.dag <(zstd -qdc "$d/win.zst")
key=$(cut -f1 sign)
[[ ${key: -4} == b1a3 ]]
cut -f1 sign |cat previous/won - |sort -u >won
test "$(wc -l <won)" == 18
echo "${key%b1a3}g1h3" >open
cat won open |sort |cmp - previous/legal
echo '18/19'
cat open
touch VERIFIED
