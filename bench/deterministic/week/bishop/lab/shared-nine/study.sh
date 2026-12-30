#!/usr/bin/env bash
# Replay all four ranks, repeat one assignment, or archive a finished run.
set -euo pipefail
export LC_ALL=C
unset WDL WDL_PIECES PRIOR_GRAPH NOMINATIONS REPAIR_EXPORT
[[ $# == 3 || $# == 5 ]] || { echo 'usage: study.sh WEEK_TOOLS NEW_DIRECTORY replay|collect|run [RANK OWNER_OR_JOB]' >&2;exit 2; }
w=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
repo=$(realpath "$week/../../..")
mode=$3
if [[ $mode != replay ]];then
    [[ $# == 5 && $4 =~ ^[0-3]$ && ( $mode == run || $mode == collect ) ]]
    r=$4
    source_dir=$(realpath "$5")
fi
mkdir "$2"
cd "$2"
tmp=$PWD
j1=xc2c4b7b5c4b5d7d6b5b6a7b6g2g4c8g4f2f3g4f3g1f3a8a2a1a2b8a6a2a6g7g5f3g5
j2=xc2c4b7b5c4b5d7d6b5b6a7b6g2g4c8g4f2f3g4f3g1f3a8a2a1a2g7g5f3g5b8a6a2a6
printf '%s\n' "$j1" "$j2" >parents
"$w/check" --positions <parents >boards
[[ $(cut -f2 boards|sort -u|wc -l) == 1 ]]
g++ -O3 -std=c++23 -I"$repo" "$week/b6/reorder/successors.cpp" -o successors
./successors 1 <parents >children
[[ $(wc -l <children) == 38 ]]
for j in "$j1" "$j2";do
    awk -v j="$j" 'index($1,j)==1{print substr($1,70),$2}' children >"$j.moves"
done
cmp "$j1.moves" "$j2.moves"
if [[ $mode == run ]];then
    export SCOUT_POLICY=counter128 SCOUT_PARENTS=0 SCOUT_GROUP=0
    awk -v r="$r" '((NR-1)%19)%4==r' children >assigned
    gpu(){
        /usr/bin/time -o "$1" -f '%e %U %M %x' nice -n16 "$w/scout" "$source_dir" "$w/check" "$w/bits" "$2" "$3"
    }
    gpu elapsed test 4000000,18000000,60000000 <assigned
    awk 'FILENAME==ARGV[1]{a[$1];next}!($1 in a)' test/signs.tsv assigned >hard
    gpu bigtime large 64000000 <hard
    mkdir cpu
    awk 'FILENAME==ARGV[1]{a[$1];next}!($1 in a)&&!b[substr($1,70)]++{print $1}' large/signs.tsv hard >todo
    cd cpu
    while read -r k;do
        m=${k:69}
        /usr/bin/time -o "$m.time" -f '%e %U %M %x' nice -n15 "$w/repair" "$m.db" "$k" white 6 28500000 16 "$(( $(date +%s)+100 ))" "$m" 2>"$m.trace"
        if [[ -s $m/win.tsv ]];then
            awk -v k2="$j2$m" '{print;print k2"\t"$2}' "$m/win.tsv" >"$m.both"
            "$w/check" <"$m.both" >"$m.sign"
            "$w/bits" <"$m.both"|cmp - "$m.sign"
        fi
    done <../todo
    source_dir=$tmp
fi
if [[ $mode != replay ]];then
    mkdir "$tmp/evidence"
    cd "$source_dir"
    cmp "$tmp/children" children
    dest=$tmp/evidence
    awk -v r="$r" '((NR-1)%19)%4==r' children |cmp - assigned
    for tag in test large;do
        awk -v tag="$tag" 'FNR>1{print tag"\t"$0}' "$tag/rounds.tsv" >>"$dest/rounds.tsv"
        awk -v tag="$tag" '{print tag"\t"$0}' "$tag/scores.tsv" >>"$dest/scores.tsv"
    done
    cat elapsed bigtime >"$dest/times"
    cat test/proofs.tsv large/proofs.tsv >"$dest/all"
    while read -r k;do
        m=${k:69}
        paste "cpu/$m/report" "cpu/$m.time" >>"$dest/attempts.tsv"
        awk -v m="$m" '{print m"\t"$0}' "cpu/$m.trace" >>"$dest/traces.tsv"
        if [[ -s cpu/$m/win.tsv ]];then cat "cpu/$m.both" >>"$dest/all";fi
    done <todo
    cd "$dest"
    "$w/check" <all >signed.tsv
    "$w/bits" <all|cmp - signed.tsv
    zstd -q -c all >proofs.zst
    mv all "$tmp/combined"
    exit
fi
for r in 0 1 2 3;do
    zstd -qdc "$d/rank$r/proofs.zst" >part
    "$w/check" <part|cmp - "$d/rank$r/signed.tsv"
    "$w/bits" <part|cmp - "$d/rank$r/signed.tsv"
    cat "$d/rank$r/signed.tsv" >>results
done
awk 'FILENAME==ARGV[1]{a[$1];next}!($1 in a)||seen[$1]++||$2!=1{exit 1}
     {s+=$3;++c[substr($1,70)]}END{for(m in c)if(c[m]!=2)exit 1;print NR-38,"histories",s,"tree nodes"}' children results
awk 'FILENAME==ARGV[1]{a[$1];next}!($1 in a){print $1}' results children|sort >missing
cut -c70- missing|sort -u
