#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")/.." && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
k=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5c6b4b5d7
rx=${k}b4a2a1a2
function expand(){
    "$w/check" --positions | "$w/expand" | cut -f1 |sort
}
printf '%s\n' "${rx}"{c8d7,d8d7,e8d7}a2a7a8a7 |expand >targets
test "$(wc -l <targets)" = 54
expand <targets >graph
for name in snapshot evidence; do
    zstd -dcq "$d/knight6/$name.zst" >"$name"
done
gzip -dc "$d/../alternatives/share/data/checked.tsv.gz" |awk -v k="$k" 'index($1,k)==1' >share
zstd -qdc "$d"/data/{queen8,witness19}/trees.zst |awk -v k="$k" 'index($1,k)==1' >queen
cat snapshot evidence share queen >donors
run(){
    local name=$1
    JOIN_SELECT=1 JOIN_COUNTER=1 "$w/join" --forest "$rx" "$2" "$3" "$name" <targets >"$name.tsv"
    cut -f1,2 "$name.tsv" >"$name.manifest"
    "$w/verify-dag" "$name" <"$name.manifest" >"$name.sign"
    "$w/verify-dag-bits" "$name" <"$name.manifest" |cmp - "$name.sign"
    awk -v n="$name" -v rx="$rx" '{t[substr($1,length(rx)+1,4)]+=$2}END{print n,t["c8d7"],t["d8d7"],t["e8d7"]}' "$name.tsv"
}
run base targets snapshot
run only graph snapshot
run cross graph donors
awk '$2==0{print $1}' cross.tsv >open
# Check the proposed interchange, separately from proof coverage.
printf '%s\n' "${k}e8d7b1c3b4a2a1a2e7e6a2a7a8a7" "${rx}e8d7a2a7a8a7b1c3e7e6" |
    "$w/check" --positions >nc3
[[ $(cut -f2 nc3 |sort -u |wc -l) = 1 ]]
# No new verified eighth move in this experiment.
cmp base.manifest cross.manifest
cmp base.manifest only.manifest
test "$(wc -l <open)" = 39
