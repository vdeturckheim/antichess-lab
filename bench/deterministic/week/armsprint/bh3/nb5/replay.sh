#!/usr/bin/env bash
# Prove each closed reply and compute the missing White strategy paths.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: replay.sh WEEK_TOOLS WHITE_TOOLS NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3";cd "$3"
base=$(head -1 "$d/../residual" |cut -f1)
[[ ${#base} == 117 && $base == *b1a3h6h5a3b5 ]]
rd=${base}c8d8
kd=${base}e8d7
tip=${kd}b5c7c8c7c6d7c7d7d2d4
bishop=${tip}f8h6c1h6
checkTrees(){
    local f=$1
    "$w/check" <"$f" >"$f.sign"
    "$w/bits" <"$f" |cmp - "$f.sign"
    awk '$2!=1||NF!=3||seen[$1]++{exit 1}' "$f.sign"
}
cat "$d"/rank*/white >trees
cp "$d/rank0/black" black
checkTrees trees
checkTrees black
awk -v k="${rd}b5c7" 'NR!=1||$1!=k{exit 1}END{if(!NR)exit 1}' black.sign
awk 'length($1)%8!=1{exit 1}END{if(NR!=30)exit 1}' trees.sign
mkdir W B
i=0
for entry in "$d"/*.white.*;do
    ((i+=1))
    k=$(cut -f1 "$entry/verify")
    [[ "$entry" == "$d/${k#"$base"}".white.* ]]
    printf '%s\t1\n' "$k" >>W/manifest
    zstd -qdc "$entry/win.zst" >"W/$i.dag"
    cat "$entry/verify" >>W/expected
done
printf '%s\t1\n' "${kd}b5d6" >B/manifest
zstd -qdc "$d/e8d7b5d6.black.14.4/win.zst" >B/1.dag
for t in verify-dag verify-dag-bits;do "$w/$t" B <B/manifest |cmp - "$d/e8d7b5d6.black.14.4/verify";done
awk 'NF!=6||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$d/e8d7b5d6.black.14.4/verify"
for t in verify verifybits;do "$white/$t" W <W/manifest |cmp - W/expected;done
awk 'NF!=6||$2!=(length($1)%8==1?1:-1){exit 1}END{if(NR!=9)exit 1}' W/expected
function moves(){
    echo "$1" |"$w/check" --positions|"$w/expand" |cut -f1 |sort
}
# The opponent replies are enumerated from history. Require the
# children of every proposed move, including every forced recapture.
moves "${rd}b5a7" >knightA
moves "${rd}b5d6" >knightD
moves "${kd}b5c7" >captures
moves "${kd}b5c7c8c7" |cmp - <(echo "${kd}b5c7c8c7c6d7")
moves "${kd}b5c7c8c7c6d7" >recaptures
moves "$tip" >push
moves "${tip}f8h6" |cmp - <(echo "$bishop")
moves "$bishop" >after
cat knightA knightD captures recaptures push after >asked
"$white/join" --forest "$base" /dev/null trees built W/manifest W <asked >observed
cut -f1,2 observed >manifest
"$white/verify" built <manifest >verified
"$white/verifybits" built <manifest |cmp - verified
awk '$2!=1 || NF!=6{exit 1}{print $1}' verified |cmp - <(awk '$2{print $1}' observed)
for part in knightA knightD captures recaptures push after;do
    awk -v label="$part" 'FILENAME==ARGV[1]{s[$1];next}
        $1 in s{n++;next}{print $1 > (label ".open")}
        END{print label,n+0,FNR}' verified "$part"
done >counts
cat counts
cmp "$d/counts" counts
[[ ! -e "$d/checked" ]] || cmp "$d/checked" verified
