#!/usr/bin/env bash
# Rebuild a proposed strategy from independent worker archives.
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_LOG_SKIP JOIN_MATERIAL JOIN_REOPEN
[[ $# == 7 && $2 =~ ^(white|black)$ && $4 =~ ^(-1|1)$ ]] || {
    echo 'usage: merge.sh WEEK_OR_WHITE_BIN SIDE ROOT SIGN JOBS RANK_PARENT NEW_DIR' >&2;exit 2;
}
z=$(realpath "$1")
array=$z/verify-dag;bits=$z/verify-dag-bits
if [[ $2 == white ]];then array=$z/verify;bits=$z/verifybits;fi
root=$3;sign=$4;jobs=$(realpath "$5");d=$(realpath "$6")
mkdir "$7";cd "$7";mkdir parts
awk 'NF!=4||$1!~/^[0-9]+$/||($3!=1&&$3!=-1)||$4!~/^[0-9]+$/||seen[$2]++{exit 1}END{if(!NR)exit 1}' "$jobs"
for rank in $(cut -f1 "$jobs"|sort -nu);do
    where="$d/rank$rank"
    awk -v r="$rank" '$1==r{print NR"\t"$2"\t"$3}' "$jobs" >wanted
    cut -f1-3 "$where/index" |sort -n |cmp - wanted
    cut -f2- "$where/index" >>unsorted
    while read -r n key result;do
        [[ $key == "$root"* ]]
        zstd -qdc "$where/$n.zst" >"parts/$n.dag"
    done <wanted
done
cut -f2,3 "$jobs" >parts/manifest
"$array" parts <parts/manifest >parts/sign
"$bits" parts <parts/manifest |cmp - parts/sign
cut -f1,2 parts/sign |cmp - parts/manifest
sort parts/sign |cmp - <(sort unsorted)
cut -f2 "$jobs" >paths
: >trees
JOIN_SELECT=1 "$z/join" "$root" paths trees parent parts/manifest parts >gaps
test ! -s gaps
printf '%s\t1\n' "$root" >parent/manifest
"$array" parent <parent/manifest >sign
"$bits" parent <parent/manifest |cmp - sign
awk -v k="$root" -v s="$sign" '$1!=k||$2!=s||NF!=6{exit 1}END{if(NR!=1)exit 1}' sign
cat sign
touch VERIFIED
