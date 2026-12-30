#!/usr/bin/env bash
# Preserve a per-trial ledger, certifying repeated successes once by exact JSON.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
cd "$2"
mkdir results
echo 'pass,corpus,strategy,parents,slot_ceiling,allocated_slots,jobs,waves,expanded,kernel_us,pack_us,rejections,overflows,verified,stm_wins,replay_nodes,wall_us,verified_per_sec' >results/metrics.csv
echo 'pass,corpus,strategy,wave,slots_per_job,jobs,expanded,solved,parts,gaps,rejections,overflows,nodes,kernel_us,pack_us' >results/waves.csv
: >results/wins.tsv
: >trees
for path in [12]-*-*; do
    IFS=- read -r pass corpus strategy <<< "$path"
    printf '%s,%s,' "$pass" "$corpus" >>results/metrics.csv
    cat "$path/summary.csv" >>results/metrics.csv
    awk -v tag="$pass,$corpus,$strategy" 'BEGIN{OFS=","}{$1=$1;print tag,$0}' "$path/calls" >>results/waves.csv
    awk -v tag="$path" '{print tag"\t"$0}' "$path/result.sign" >>results/wins.tsv
    cat "$path/result" >>trees
done
sort -u trees >all.tsv
gzip -nc all.tsv >results/verified.tsv.gz
awk -F, '
    BEGIN{OFS=","; print "strategy,corpus,trials,verified,eligible,wall_us,verified_per_sec"}
    NR>1{
        for(j=0;j<2;j++){
            k=$3","(j ? $2 : "all")
            d[k]++; n[k]+=$14; total[k]+=$4; elapsed[k]+=$17
        }
    }
    END{for(k in d)print k,d[k],n[k],total[k],elapsed[k],n[k]*1e6/elapsed[k]}
' results/metrics.csv |{ read -r header;echo "$header";sort; } >results/summary.csv
(cd results;sha256sum *.csv *.tsv *.gz >SHA256SUMS)
grep ',all,' results/summary.csv

"$p/replay.sh" "$b" "$PWD/results"
