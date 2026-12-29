#!/usr/bin/env bash
# Same ordered histories. Reuse a full socket on the same host, with the
# same independent full-history verification and lane audit in both arms.
set -euo pipefail
export LC_ALL=C PASSES=1 DISCOUNT=14 OMP_NUM_THREADS=2
unset ORDER_MOVE BOOK FISH HINTS FRONTIER_TT SCREEN_RATIO
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
owner=$(realpath "$2")
audit=$(realpath "$3")
policy=$4
mkdir "$5"
cd "$5"
"$b/check" --positions <"$p/keys" >positions
[[ $(wc -l <positions) == 105 && -S $owner/.frontier/socket ]]
echo 'worker,policy,trial,arm,threads,verified,black,white,expanded,wall_us'
trial=0
for arm in ${ORDER:-cpu gpu gpu cpu};do
    trial=$((trial+1))
    dir=$PWD/$trial
    t0=$(date +%s%N)
    if [[ $arm == cpu ]];then
        threads=${WORKERS:-6}
        bash "$p/../../../solve.sh" "$b" "$p/keys" "$dir" 5200000 "$threads"
        n=$(awk -F, 'NR>1{n+=$9}END{print n}' "$dir/attempts.csv")
    elif [[ $arm == gpu ]];then
        mkdir "$dir"
        cp positions "$dir/tasks"
        (cd "$owner"; PROOFS="$dir" SCORES="$dir/scores" ./request 10400000 0 "$policy" "$dir")
        shopt -s nullglob
        for f in "$dir"/*.json;do
            k=${f##*/}
            printf '%s\t' "${k%.json}"
            cat "$f"
        done >"$dir/proofs.tsv"
        "$b/check" <"$dir/proofs.tsv" >"$dir/verified.tsv"
        awk '$5!=0{print $1"\t"$5}' "$dir/scores" |sort |cmp - <(cut -f1,2 "$dir/verified.tsv"|sort)
        IFS=, read -r budget threads _ mode _ _ n _ < <(tail -1 "$dir/out")
        [[ $threads =~ ^[1-9][0-9]*$ && $mode == "$policy" && $budget == 10400000 ]]
    else exit 2;fi
    "$audit" <"$dir/proofs.tsv" |cmp - "$dir/verified.tsv"
    t1=$(date +%s%N)
    awk -v id="${ID:-A}" -v policy="$policy" -v t="$trial" -v a="$arm" -v m="$threads" -v n="$n" -v u="$(((t1-t0)/1000))" \
        'BEGIN{OFS=","}{v[$2]++}END{print id,policy,t,a,m,NR,v[1]+0,v[-1]+0,n,u}' "$dir/verified.tsv"
    cut -f1,2 "$dir/verified.tsv"|sort >"$dir/signs"
    if ((trial>1));then cmp 1/signs "$dir/signs";fi
done
