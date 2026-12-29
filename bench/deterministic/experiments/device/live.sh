#!/usr/bin/env bash
# Run from the directory of an existing full service using its normal client.
# The server's private index and socket must be ready on the same Linux host.
set -euo pipefail
umask 077
export LC_ALL=C OMP_NUM_THREADS=2
: "${LEAF_INDEX:?}" "${LEAF_SHARDS:?}"
unset FRONTIER_TT
d=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
w=$(realpath -m "$2")
mode=${3:-normal}
mkdir "$w"
if [[ $mode == normal ]];then
    cp "$d/roots.tsv" "$w/small"
    head -30 "$w/small" >"$w/deep"
    runs=(warm small deep)
elif [[ $mode == mixed ]];then
    r=$d/../../results
    awk '$2!="unknown"&&!seen[$1]++{print}' "$r"/cut/{A,B,C,D}.tsv "$r"/pairs/{A,B,C,D}.tsv >"$w/signs"
    cut -f1 "$w/signs" |"$b/check" --positions >"$w/mixed"
    runs=(mixed)
else exit 2;fi
for round in "${runs[@]}";do
    budget=240000
    f=$w/small
    if [[ $round == deep ]];then budget=1000000;f=$w/deep;fi
    if [[ $round == mixed ]];then budget=${SLOTS:-4000000};f=$w/mixed;fi
    cut -f1 "$f" |"$b/check" --positions |cmp - "$f"
    for policy in bands128 counter128 negamax128 material128;do
        if [[ $round == warm && $policy != bands128 ]];then continue;fi
        if [[ $round == mixed && $policy != "${POLICY:-bands128}" ]];then continue;fi
        for tt in 0 1;do
            if [[ $tt == 1 ]];then
                [[ $round == mixed ]] || break
                export FRONTIER_TT=1
            fi
            dir=$w/$round.$policy.$tt
            mkdir "$dir"
            cp "$f" "$dir/tasks"
            PROOFS=$dir SCORES=$dir/scores ./search.db "$budget" 0 "$policy" <"$f" >"$dir/output"
            unset FRONTIER_TT
            tail -1 "$dir/output"|cut -d, -f1-8|sed "s/^/$round,$tt,/"|tee -a "$w/log"
            awk '$5!=0{print $1"\t"$5}' "$dir/scores"|sort >"$dir/expected"
            : >"$dir/all"
            shopt -s nullglob
            for cert in "$dir"/*.json;do
                printf '%s\t' "$(basename "$cert" .json)"
                cat "$cert"
            done >"$dir/all"
            if [[ -s $dir/all ]];then "$b/check" <"$dir/all" >"$dir/verified";else : >"$dir/verified";fi
            cut -f1,2 "$dir/verified" |sort >"$dir/checked"
            cmp "$dir/expected" "$dir/checked"
            if [[ $round == mixed ]];then
                awk 'FILENAME==ARGV[1]{s[$1]=$2;next} s[$1]!=$2{exit 1}
                     {n[$2]++}END{print "wins",n[1]+0,"losses",n[-1]+0}' "$w/signs" "$dir/checked"
            fi
        done
    done
done
