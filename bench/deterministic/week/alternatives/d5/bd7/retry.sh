#!/usr/bin/env bash
# Rediscover the two extra batches for one lane after offline replay.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0 SCOUT_POLICY=counter128
[[ $# == 5 && $4 =~ ^[ABCD]$ ]] || { echo 'usage: retry.sh WEEK_BIN OWNER REPLAY_DIRECTORY A|B|C|D NEW_DIRECTORY' >&2;exit 1; }
d=$(cd "$(dirname "$0")" && pwd)/$4
w=$(realpath "$1")
owner=$(realpath "$2")
replay=$(realpath "$3")
mkdir "$5";cd "$5"
zstd -qdc "$d/all.zst" >baseline
"$w/check" <baseline >baseline.sign
"$w/bits" <baseline |cmp - baseline.sign
"$replay/chain" baseline.sign 7 85000 <"$d/roots" >scheduled
zstd -qdc "$d/extensions.zst" |cmp - scheduled
cut -f1 scheduled |"$w/check" --positions |awk '$3!="w"{exit 1}{print $0"\t1"}' >tasks
"$w/scout" "$owner" "$w/check" "$w/bits" gpu 96000,960000,7800000 <tasks
i=0
while IFS=, read -r k rest;do
    i=$((i+1))
    "$w/jobs/split" "$k" white 16600000 14 5 6 "$i.legs" >>cpu 2>>times.csv
done <"$d/cpu.csv"
cat *.legs |cmp - <(zstd -qdc "$d/legs.zst")
compare(){
    zstd -qdc "$2" >reference
    if [[ ! -s reference ]];then
        test -f "$1" && test ! -s "$1" || return 1
        return 0
    fi
    # Split jobs can overlap. Verify precisely the first occurrence used
    # in assembly, and require byte identity for the entire CPU output.
    if [[ $1 == cpu ]];then cmp "$1" reference;fi
    for f in "$1" reference;do
        awk '!seen[$1]++' "$f" >unique
        "$w/check" <unique >"$f.sign"
        "$w/bits" <unique|cmp - "$f.sign"
    done
    cmp <(cut -f1,2 "$1.sign"|sort) <(cut -f1,2 reference.sign|sort)
}
compare gpu/proofs.tsv "$d/run2.zst"
compare cpu "$d/select.zst"
echo "Matched GPU and CPU signed outcomes for lane $4"
