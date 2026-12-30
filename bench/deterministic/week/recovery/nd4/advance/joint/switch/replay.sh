#!/usr/bin/env bash
# Replay the published joint cut and three alternate Black decisions on
# two exact histories. A proposed suffix cannot supply an outcome by itself.
set -euo pipefail
export LC_ALL=C
umask 077
unset NOMINATIONS PRIOR_GRAPH REPAIR_EXPORT
[[ $# == 4 ]] || { echo 'usage: replay.sh BIN JOINT_SOURCE JOINT_AFTER NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
audit=$(realpath "$2/audit")
prior=$(realpath "$3")
s=$(cd "$(dirname "$0")" && pwd)
[[ -f $prior/COMPLETE && -s $prior/expected && -s $prior/updated ]]
mkdir "$4";cd "$4"
root=xc2c4b8c6d2d4
p=${root}c6d4d1d4g7g5c1g5a7a6
q=${p}d4d7e8d7g5e7g8e7
b=${p}g5e7g8e7d4d7e8d7
check(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
}
"$audit" "$prior/updated" "$prior/expected" |cmp - "$prior/active"
# Remove only the three White move subtrees at the selected two prefixes.
strip(){
    awk -v q="$q" -v b="$b" '
        (index($1,q)==1 || index($1,b)==1) &&
        substr($1,length(q)+1,4)~/^(b1d2|e1d2|g2g4)$/ {next}
        {print}' "$1"
}
strip "$prior/expected" >gaps
strip "$prior/updated" >support
[[ $(wc -l <gaps) == 51 ]]
zstd -qdc "$s/wins.zst" >selected
cat "$s/holes" >selected.gaps
awk -v p="$q" 'index($1,p)!=1{exit 1}
    substr($1,length(p)+1)!~/^(b1d2h8g8|e1d2e7d5c4d5f8d6|g2g4e7d5c4d5f8d6)....$/{exit 1}
    END{if(NR!=66)exit 1}' selected selected.gaps
check selected
awk '{print $1,$2,$3}' selected.sign |cmp - <(awk '{print $1,$3,$4}' "$s/sources")
count=59
if [[ ${DEEP:-0} == 1 ]];then
    zstd -qdc "$s/deeper.zst" >>selected
    cp "$s/deeper.holes" selected.gaps
    count=205
fi
[[ $(wc -l <selected.gaps) == 7 ]]
awk -v p="$q" 'index($1,p)!=1{exit 1}' selected selected.gaps
for order in "$q" "$b";do
    for f in selected selected.gaps;do
        sed "s/^$q/$order/" "$f" >"$order.$f"
    done
    check "$order.selected"
    awk -v n="$count" '$2!=1{exit 1}END{if(NR!=n)exit 1}' "$order.selected.sign"
    cat "$order.selected" >>support
    cat "$order.selected.gaps" >>gaps
done
# Re-enumerate every White move and validate every edge from 2.d4.
"$audit" support gaps >active
check support
"$w/check" --positions <gaps >positions
awk -F '\t' '!seen[$2]++{print $1}' positions >queue
awk '{board[$2 FS $3 FS $4 FS $5]++;fen[$2 FS $3 FS $4 FS $5 FS $6 FS $7]++}
     END{if(NR!=65||length(board)!=30||length(fen)!=32)exit 1;print "OPEN",NR,length(board),length(fen)}' positions
awk '{s+=$3}END{print "WITNESSES",NR,s}' support.sign
# Make a private zero-search reconstruction that can resume independently.
"$w/book" proof.db add <support
awk '{print $1,0}' support gaps >paths
PRIOR_GRAPH=$PWD/paths "$w/repair" proof.db "$root" black 0 1 16 1 result
[[ ! -s result/win.tsv ]]
sort gaps |cmp - <(sort result/gaps)
touch COMPLETE
