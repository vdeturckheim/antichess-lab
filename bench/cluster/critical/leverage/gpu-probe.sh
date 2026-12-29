#!/usr/bin/env bash
# Run from a configured d6-48 worker with LEAF_INDEX and LEAF_SHARDS.
# Uses the frozen cohort reconstructed from cpu-summary.tsv.gz.
set -euo pipefail
: "${LEAF_INDEX:?}" "${LEAF_SHARDS:?}"
export LC_ALL=C OMP_NUM_THREADS=2
scripts=$(cd "$(dirname "$0")" && pwd)
out=$(realpath -m "$1")
mkdir "$out"
for phase in t1 t3;do
    budget=16000000
    [[ $phase == t1 ]] || budget=4000000
    gzip -dc "$scripts/cpu-summary.tsv.gz" |
      awk -F'\t' -v phase="$phase" 'FILENAME==ARGV[1]{a[$1]=1;next}
        $1==phase && (substr($2,1,21) in a){print $2"\t"$3}' seed - |
      sort -u >"$out/$phase"
    n=$(wc -l <"$out/$phase")
    (( n>0 && n<=480 && budget*n<=1800000000 ))
    for mode in material128 counter128 bands128 negamax128;do
        dir="$out/$phase-$mode"
        mkdir -p "$dir/trees"
        PROOFS="$dir/trees" SCORES="$dir/scores" ./gpu "$budget" 0 "$mode" <"$out/$phase" >"$dir/csv"
        [[ $(wc -l <"$dir/scores") == "$n" ]]
        tail -1 "$dir/csv" |cut -d, -f1-8
        shopt -s nullglob
        : >"$dir/rows"
        for f in "$dir"/trees/*.json;do
            k=${f##*/};printf '%s\t' "${k%.json}" >>"$dir/rows"
            cat "$f" >>"$dir/rows"
        done
        if [[ -s "$dir/rows" ]];then ./audit <"$dir/rows" >"$dir/audited";fi
    done
done
