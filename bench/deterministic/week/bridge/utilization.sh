#!/usr/bin/env bash
# All samples include background work. Hardware counters are whole-machine.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
data=${1:-$p/overlap}
echo 'rank,mode,threads,tasks,cpu_proofs,cpu_ms,cuda_proofs,cuda_ms,elapsed_ms,cpu_busy_pct,mean_gpu_pct,under_5_gpu_pct,samples'
tests=(both3 parallel3 parallel6 parallel8 parallel10)
if [[ ${2:-} == repeat ]];then tests=(parallel8 parallel10);fi
for id in A B C D;do
    for test in "${tests[@]}";do
        d=$data/$id/$test
        read -r rank n c cpu g gpu wall <"$d/metrics"
        read -r expected tasks successes a wins b <"$p/match/$id/metrics"
        [[ $expected == "$rank" && $n == "$tasks" && $c == "$successes" && $g == "$wins" ]]
        printf '%s,%s,%s,%s,%s,%s,%s,%s,%s,' "$id" "${test%%[0-9]*}" "${test##*[a-z]}" "$n" "$c" "$cpu" "$g" "$gpu" "$wall"
        awk '{s=0;for(i=2;i<=9;i++)s+=$i;idle=$5+$6}
             NR==1{first=s;orig=idle}
             END{if(NR!=2||s<=first)exit 1;printf "%.1f,",100*(1-(idle-orig)/(s-first))}' "$d/before" "$d/after"
        awk -F, 'NF!=3||$1!~/^[0-9]+$/{exit 1}
             {s+=$1;low+=($1<5)}
             END{if(!NR)exit 1;printf "%.1f,%.1f,%d\n",s/NR,100*low/NR,NR}' "$d/gpu.csv"
    done
done
