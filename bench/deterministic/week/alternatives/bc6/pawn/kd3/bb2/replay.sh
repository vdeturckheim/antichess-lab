#!/usr/bin/env bash
# Require the checked parent directory. Derive one strategy from a different
# incoming history, then verify all thirty-nine at their target full histories.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: replay.sh PARENT_REPLAY_DIRECTORY NEW_DIRECTORY' >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
parent=$(realpath "$1")
week=${WEEK_DIR:-$(cd "$here/../../../../.." && pwd)}
repo=$(cd "$week/../../.." && pwd)
mkdir "$2";cd "$2"
if [[ -x $parent/join ]];then
    join=$parent/join
else
    "${CXX:-g++}" -std=c++23 -O3 -I"$repo" "$week/bridge/join.cpp" -o join
    join=$PWD/join
fi
from=$(cat "$here/donor")
to=$(head -1 "$here/sign.tsv" |cut -f1)
awk -v k="$from" '{print $1 "\t" ($1==k); if ($1==k) n++}END{if(n!=1)exit 1}' "$parent/manifest" >select
"$join" "$to" /dev/null /dev/null moves select "$parent/moves" >uncovered
[[ ! -s uncovered && -s moves/1.dag ]]
zstd -dc "$here/other.zst" | awk '
 BEGIN {n=1}
 /^@/ {
    if(out) close(out)
    k=substr($0,2)
    if(k!~/^x[a-h1-8nbqrk]+$/ || seen[k]++)exit 1
    print k
    out="moves/" (++n) ".dag"
    printf "" >out
    next
 }
 !out || !/^[a-h][1-8][a-h][1-8][nbqrk]?$/ {exit 1}
 {print >out}
 END{if(n!=39)exit 1}' >keys
{ echo "$to";cat keys; } |awk '{print $1 "\t1"}' >manifest
for tool in verify verifybits;do
    /usr/bin/time -f "%e %M" -o "$tool.time" "$parent/$tool" moves <manifest >"$tool.tsv"
    cmp "$tool.tsv" "$here/sign.tsv"
done
head -11 manifest >short
"$join" "$(cat "$here/root")" /dev/null /dev/null shallow short moves >remaining
"$join" "$(cat "$here/root")" /dev/null /dev/null deeper manifest moves >promotions
cmp remaining "$here/open.tsv"
cmp promotions "$here/promotions.tsv"
echo "39 accepted Black wins and 3 open replies to ...Bb2."
