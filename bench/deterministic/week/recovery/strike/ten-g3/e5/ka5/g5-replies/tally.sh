#!/usr/bin/env bash
# Count distinct legal Black choices after 19.g5. Multiple strategies
# against one move always contribute at most one result.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3";cd "$3"
bash "$d/replay.sh" "$w" "$white" cpu
cp cpu/closed checked
for rank in 0 1 2 3;do
    gzip -dc "$d/gpu$rank/trees.gz" >trees
    if [[ -s trees ]];then
        "$w/check" <trees >"gpu$rank"
        "$w/bits" <trees|cmp - "gpu$rank"
        awk '$2!=1{exit 1}{print $1}' "gpu$rank" >>checked
    fi
done
key=$(cat "$d/../root")g3g4a5b4c3b4h8d8g4g5e7g6
zstd -qdc "$d/../e4/win.zst" >1.dag
[[ $(head -1 1.dag) == e3e4 ]]
printf '%s\t1\n' "$key" >manifest
for tool in verify verifybits;do
    "$white/$tool" . <manifest >"$tool.sign"
    cmp "$tool.sign" "$d/../e4/verify.tsv"
done
awk -v k="$key" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' verify.sign
echo "$key" >>checked
sort -u checked >wins
comm -13 cpu/legal wins|cmp - /dev/null
comm -23 cpu/legal wins >remaining
[[ $(wc -l <wins) == 14 && $(wc -l <remaining) == 12 ]]
wc -l wins remaining
cut -c150- remaining|paste -sd' ' -
