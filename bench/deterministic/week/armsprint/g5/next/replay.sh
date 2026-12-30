#!/usr/bin/env bash
# Offline validation. Each alternative starts from the full game history.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: bash replay.sh WEEK_BIN WHITE_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath -e "$1")
v=$(realpath -e "$2")
mkdir -- "$3"
cd "$3"
zstd -qdc "$d/trees.zst" >trees
"$w/check" <trees >tree.sign
"$w/bits" <trees |cmp - tree.sign
cmp tree.sign "$d/tree.sign"
awk '$2!=1 || seen[$1]++ {exit 1}' tree.sign
while read -r tag h;do
    echo "$h" |"$w/check" --positions |"$w/expand" |cut -f1 |sort |
        awk -v t="$tag" '{print $1 "\t" t}'
done <"$d/groups" >cases
cut -f1 cases >keys
cut -d' ' -f2 "$d/groups" >hints
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN WDL_PIECES
"$w/join" --forest "$(cat "$d/root")" hints trees black <keys >arms
"$w/verify-dag" black <arms >signed
"$w/verify-dag-bits" black <arms |cmp - signed
cmp signed "$d/signed"
awk '$2!=1{exit 1}' signed
awk '$2{print $1}' arms |cmp - <(cut -f1 signed)
awk '!$2{print $1}' arms |cmp - "$d/uncovered"
paste cases arms |awk '$1!=$3{exit 1} {count[$2]++;ok[$2]+=$4} END{for(i in count) print i,ok[i],count[i]}' |sort
# A fresh replay for both K moves before Kxd2. The paths reunite after
# the capture. An identical position by itself cannot certify this.
awk 'seen[$0]++{exit 1}' "$d/white.keys"
mkdir white
i=0
while read -r n key;do
    ((++i))
    zstd -qdc "$d/$n.zst" >"white/$i.dag"
    printf '%s\t1\n' "$key"
done <"$d/white.keys" >manifest
"$v/verify" white <manifest >checked
"${WHITE_BITS:-$v/verifybits}" white <manifest |cmp - checked
cmp checked "$d/white.sign"
awk 'NR==FNR{key[NR]=$1;rows=NR;next} NF!=6 || key[FNR]!=$1 || $2!=(length($1)==134?-1:1){exit 1}
     END{if(FNR!=rows||rows<2) exit 1}' manifest checked
echo 'PASS. Black subproofs and White replies replayed under both move generators.'
