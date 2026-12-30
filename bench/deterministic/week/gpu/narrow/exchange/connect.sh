#!/usr/bin/env bash
# Test whether the 9...Qc7 strategy is complete on the exact 9.Ne2 prefix.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_MATERIAL JOIN_REOPEN
[[ $# == 2 || $# == 3 ]] || { echo 'usage: connect.sh WEEK_BIN NEW_DIR [AFTER_17_CXD5_DAG]' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
q=$(realpath "$d/../../../alternatives/bc6/pawn/qc7")
w=$(realpath "$1")
if (( $#==3 ));then stream=$(realpath "$3");fi
mkdir "$2";cd "$2"
bash "$d/replay.sh" "$w" checked >replayed
key=$(head -1 checked/checks|cut -b1-69)
[[ ${key:65} == g1e2 ]]
leaf=${key}d8c7f2f4c7f4e3f4e7e5f4e5f8d6e5d6g8e7d6e7e8e7e2d4c5d4d2e2d7d5c4d5
for i in 1 2;do
    zstd -qdc "$q/rank$i/extra.zst" >"checked/dag/$((7+i)).dag"
    cut -f1,2 "$q/rank$i/sign" >>checked/dag/manifest
done
zstd -qdc "$q/rank1/wins.zst" |awk -v k="$key" 'index($1,k)==1' >queen
"$w/check" <queen >verify
"$w/bits" <queen |cmp - verify
awk '$2!=1{exit 1}END{if(NR!=20)exit 1}' verify
cat checked/trees queen >trees
echo "$leaf" >path
if (( $#==3 ));then
    cp "$stream" checked/dag/10.dag
    printf '%s\t1\n' "$leaf" >>checked/dag/manifest
fi
for v in verify-dag verify-dag-bits;do
    "$w/$v" checked/dag <checked/dag/manifest >"checked/$v"
done
cmp checked/verify-dag checked/verify-dag-bits
awk '$2!=1||NF!=6{exit 1}END{if(NR!=expected)exit 1}' expected=$((7+$#)) checked/verify-dag
JOIN_SELECT=1 "$w/join" "$key" path trees joined checked/dag/manifest checked/dag >gaps
if (( $#==2 ));then
    cut -f1 gaps |cmp - <(echo "$leaf")
    test ! -e joined/1.dag
    cat gaps;touch OPEN
else
    test ! -s gaps
    printf '%s\t1\n' "$key" >joined/manifest
    "$w/verify-dag" joined <joined/manifest >sign
    "$w/verify-dag-bits" joined <joined/manifest |cmp - sign
    awk -v k="$key" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' sign
    cat sign;touch VERIFIED
fi
