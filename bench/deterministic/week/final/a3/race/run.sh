#!/usr/bin/env bash
# Identical cold starts and CPU limits. Optional CUDA batch after the
# initial split. Always check the reconstructed root twice.
set -euo pipefail
export LC_ALL=C
unset WDL WDL_PIECES PRIOR_GRAPH NOMINATIONS REPAIR_EXPORT
[[ $# == 4 ]] || { echo "usage: bash run.sh TOOLS OWNER cpu|cpu16|cpu64|delay|CUDA_POLICY NEW_DIR" >&2;exit 2; }
w=$(realpath "$1")
policy=$3
case "$policy" in
    cpu|cpu16|cpu64|delay) ;;
    *) owner=$(realpath "$2");;
esac
mkdir -- "$4";cd "$4"
k=xc2c4b7b5c4b5d7d6a2a3
end=$(( $(date +%s)+520 ))
"$w/repair" fresh.db "$k" black 1 64000000 16 "$end" first 2>first.trace
[[ $(wc -l <first/gaps) == 10 ]]
prior=$PWD/first/graph
steps=25
if [[ $policy == delay ]];then
    # One extra normal leaf search before starting the next block.
    PRIOR_GRAPH="$prior" "$w/repair" fresh.db "$k" black 1 64000000 16 "$end" middle 2>middle.trace
    prior=$PWD/middle/graph
    steps=24
elif [[ "$policy" != cpu ]];then
    export SCOUT_GROUP=0 SCOUT_PARENTS=0 SCOUT_POLICY="$policy"
    "$w/check" --positions <first/gaps |awk '{print $0"\t"($3=="b"?1:-1)"\t1"}' >tasks
    if [[ $policy == cpu16 || $policy == cpu64 ]];then
        # Split the same frontier as CUDA. Only whole, replayed roots go
        # back into the library. Three single-threaded jobs per worker.
        mkdir batch
        cap=$(( ${policy#cpu} * 1000000 ))
        ids=()
        for i in 0 1 2;do
            (
                while read -r history;do
                    "$w/jobs/split" "$history" black "$cap" 16 4 1 "batch/$history.open" \
                        >"batch/$history.rows" 2>"batch/$history.log"
                    awk -v k="$history" '$1==k' "batch/$history.rows" >>"batch/$i.proofs"
                    cat "batch/$history.log" >>"batch/$i.csv"
                done < <(awk -v i="$i" '(NR-1)%3==i{print $1}' tasks)
            )&
            ids+=("$!")
        done
        for pid in "${ids[@]}";do wait "$pid";done
        cat batch/[012].csv >batch/search.csv
        cat batch/[012].proofs|sort >batch/proofs.tsv
        "$w/check" <batch/proofs.tsv >batch/signs.tsv
        "$w/bits" <batch/proofs.tsv|cmp - batch/signs.tsv
        awk 'FILENAME==ARGV[1]{a[$1];next}!($1 in a)||seen[$1]++{exit 1}' tasks batch/signs.tsv
    else
        "$w/scout" "$owner" "$w/check" "$w/bits" batch 16000000 <tasks
    fi
    "$w/book" fresh.db add <batch/proofs.tsv
fi
PRIOR_GRAPH="$prior" "$w/repair" fresh.db "$k" black "$steps" 64000000 16 "$end" done 2>second.trace
cat first.trace >trace
if [[ $policy == delay ]];then cat middle.trace >>trace;fi
cat second.trace >>trace
cat done/report
if [[ -s done/win.tsv ]];then
    "$w/check" <done/win.tsv >signed
    "$w/bits" <done/win.tsv|cmp - signed
    awk -v k="$k" 'NR!=1||$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' signed
    sha256sum done/win.tsv |cut -d' ' -f1 >digest
    echo "verified"
fi
