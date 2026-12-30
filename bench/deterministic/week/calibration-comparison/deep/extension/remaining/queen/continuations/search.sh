#!/usr/bin/env bash
# Regenerate one rank on Linux in an empty directory.
set -euo pipefail
export LC_ALL=C REPAIR_EXPORT=1
[[ $# == 4 && "$3" =~ ^[0-3]$ ]] || { echo 'usage: search.sh WEEK_TOOLS OWNER RANK NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
owner=$(realpath "$2")
r=$3
mkdir "$4";cd "$4"
ulimit -c 0
ulimit -v 5400000
for branch in queen2 queenking;do
    mkdir "$branch"
    cd "$branch"
    side=black;args=(33300000 16 4 8)
    if [[ $branch == queenking ]];then side=white;args=(48300000 14 6 10);fi
    awk -v s=$side '((length($1)==45)==(s=="black")){print $1}' "$d/rank$r/split.tsv" >mine
    i=0
    while read -r k;do
        ((++i))
        /usr/bin/time -o "$i.time" -f '%e %M %x' nice -n15 "$w/jobs/split" "$k" "$side" "${args[@]}" \
            "$i.open" >"$i.trees" 2>"$i.log"
        if [[ -s $i.trees ]];then
            "$w/check" <"$i.trees" >"$i.checked"
            "$w/bits" <"$i.trees" |cmp - "$i.checked"
        fi
        if [[ ! -s $i.open ]];then continue;fi
        mkdir "$i"
        if [[ $side == white ]];then
            export SCOUT_POLICY=counter128 SCOUT_PARENTS=0 SCOUT_GROUP=0
            "$w/check" --positions <"$i.open" |awk '{print $0"\t1"}' >"$i/targets"
            "$w/scout" "$owner" "$w/check" "$w/bits" "$i/cuda" 160000,960000,4400000 <"$i/targets" >"$i/metrics"
            "$w/book" q.db add <"$i/cuda/proofs.tsv" 2>"$i/gpulog"
        fi
        cut -f1 "$i.trees" |cat - "$i.open" |awk '{print $1"\t0"}' >"$i/init"
        "$w/book" q.db add <"$i.trees" 2>"$i/cache"
    done <mine
    for wave in 1 2 3;do
        i=0
        case $wave in
            1) cap=7300000;steps=10; if [[ $side == white ]];then steps=12;fi ;;
            2) cap=14600000;steps=17; if [[ $side == white ]];then steps=20;fi ;;
            3) cap=21900000;steps=24 ;;
        esac
        while read -r k;do
            ((++i))
            if [[ ! -s $i.open || -f $i/solved ]];then continue;fi
            export PRIOR_GRAPH=$PWD/$i/init
            if ((wave>1));then export PRIOR_GRAPH=$PWD/$i/$((wave-1))/graph;fi
            dir=$i/$wave
            /usr/bin/time -o "$dir.time" -f '%e %M %x' nice -n15 "$w/repair" q.db "$k" "$side" \
                "$steps" "$cap" 16 $(($(date +%s)+175)) "$dir" 2>"$dir.trace"
            for file in win internal;do
                f=$dir/$file.tsv
                if [[ -s $f ]];then
                    "$w/check" <"$f" >"$f.sign"
                    "$w/bits" <"$f" |cmp - "$f.sign"
                    if [[ $file == win ]];then touch "$i/solved";fi
                fi
            done
        done <mine
    done
    cd ..
done
bash "$d/collect.sh" . "rank$r"
