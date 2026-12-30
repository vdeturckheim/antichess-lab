#!/usr/bin/env bash
# Full aggregate of the four previous 29th-move donor boards and the new line.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: connect.sh WEEK_BIN SIX_DIR NEW_DIR' >&2;exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$1")
old=$(realpath "$here/../..")
six=$(realpath "$2")
mkdir "$3";cd "$3"
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN JOIN_LOG_SKIP
r=$(sed -n '2p' "$old/../../../rh4/rooks")
kc=${r%h6c1a1c1}
r8=${r}h8g8
h2=${r8}h4h2
offer=${h2}g3h2
g1=${offer}c1g1
p=${g1}h2g1b
kids(){ echo "$1"|"$week/check" --positions|"$week/expand"|cut -f1 |sort; }
[[ $(kids "$kc") == "${kc}h6c1" && $(kids "${kc}h6c1") == "$r" ]]
[[ $(kids "$r8" |wc -l) == 29 && $(kids "$h2") == "$offer" ]]
[[ $(kids "$offer"|wc -l) == 19 && $(kids "$p"|wc -l) == 11 ]]
zstd -dc "$here/direct.zst" >trees
for c in check bits;do
    "$week/$c" <trees >"$c.tsv"
    cmp "$c.tsv" "$here/direct.tsv"
done
zstd -dc "$old/../../proofs.zst" |awk -v r="$r8" -v o="$offer" -v p="$p" '
    index($1,r)==1&&length($1)==length(r)+4{print;a++}
    index($1,o)==1&&length($1)==length(o)+4{print;b++}
    index($1,p)==1&&length($1)==length(p)+4{print;c++}
    END{if(a!=27||b!=14||c!=5)exit 1}' >>trees
# The f-pawn advance reaches a prior donor after the next king move.
for m in b2 b3 b4 c2 d2;do echo "${p}c3${m}f7f5";done >paths
# On 31.a4 the en passant marker a3 is inert, but stays in the board key.
# Give the first legal move from the alternate order to reach an exact key.
printf '%s\n' "${p}c3b2f7f5a2a4h7g5" "${p}c3b3f7f5a2a4h7g5" "${p}c3b4f7f5a2a4c8c7" >>paths
mkdir inputs
n=0
archive(){
    n=$((n+1))
    printf '%s\t1\n' "$1" >>inputs/manifest
    zstd -dc "$2" >"inputs/$n.dag"
}
archive "${r8}h4g4g8g4" "$old/rh2/connected.zst"
archive "${offer}a2a3" "$old/a3/strategy.zst"
archive "${offer}a2a4" "$old/last/a4.zst"
archive "${offer}c3c2" "$here/../strategy.zst"
archive "${offer}c1a1" "$here/../ra1/strategy.zst"
archive "${p}c3d4g1d4" "$old/last/4.zst"
n=$((n+1))
cp "$here/a4.dag" "inputs/$n.dag"
printf '%s\t1\n' "${p}c3b4f7f5b4c5g1c5a2a4" >>inputs/manifest
for s in b2a1 b2a3 b3a4 b4a5 b4b5 d2e1;do
    n=$((n+1))
    printf '%s\t1\n' "${p}c3${s:0:2}f7f5$s" >>inputs/manifest
    ln -s "$six/$s.dag" "inputs/$n.dag"
done
printf '%s\n' "$kc" "$h2" "$g1" >roots
"$week/join" --forest "$kc" paths trees joined inputs/manifest inputs <roots >status
awk 'NF!=3||$2!=1||$3!=0{exit 1}END{if(NR!=3)exit 1}' status
cut -f1,2 status >joined/manifest
cat status
