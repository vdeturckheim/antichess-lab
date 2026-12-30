#!/usr/bin/env bash
# Replay the original branches and substitute the new verified 17.Kd1 DAG.
set -euo pipefail
export LC_ALL=C JOIN_COUNTER=1 JOIN_SELECT=1
unset JOIN_MATERIAL
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
bash "$p/kd1/replay.sh" "$w" kd1
zstd -qdc "$p/../knight6/evidence.zst" >trees
"$w/check" <trees >sign
"$w/bits" <trees|cmp - sign
cmp sign "$p/../knight6/evidence.sign"
key=$(cut -f1 "$p/kd1/manifest")
k=${key%e1d1}
[[ ${#k} == 129 && ${k:57:4} == c4c5 ]]
echo "$k"|"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
awk -v k="$k" 'index($1,k)==1 && length($1)==length(k)+4{
    if($2!=1)exit 1
    print $1
}' sign kd1/root/sign|sort -u >covered
comm -13 legal covered |cmp - /dev/null
[[ $(wc -l <legal) == 11 && $(wc -l <covered) == 9 ]]
comm -23 legal covered >open
printf '%s\n' "$k"{d2d3,f2f3}|cmp - open
rc=0
"$w/join" "${k:0:61}" "$p/../knight6/choices" trees partial "$p/kd1/manifest" kd1/root >gaps || rc=$?
[[ ($rc == 0 || $rc == 2) && ! -e partial/1.dag ]]
awk '$2!="missing"{exit 1}{print $1}' gaps >todo
printf '%s\n' "$k"{d2d3,f2f3b3f3g2f3}|cmp - todo
cat gaps
