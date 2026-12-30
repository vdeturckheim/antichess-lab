#!/usr/bin/env bash
# Recompute the original and reordered queues, replay each proof, match
# each result to the requested color and display counts by worker.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
printf 'worker\twave\tarm\tverified\trequested\tnodes\tservice_ms\twall_us\trepeats\n' >results.tsv
for rank in 0 1 2 3;do
    p=$d/data/$rank
    bash "$d/verify.sh" "$w" "$p" "$rank" >"rows$rank"
    while read -r wave arm verified requested nodes;do
        f=$p/$wave
        read -r _ n before after <"$f/selection"
        [[ $n == 300 ]]
        reps=$before
        if [[ $arm == new ]];then reps=$after;fi
        ms=$(awk 'NR>1{s+=$10}END{printf "%.3f",s}' "$f/$arm/rounds.tsv")
        us=$(awk 'NR==2{print $5}' "$f/$arm/COMPLETE")
        printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$rank" "$wave" "$arm" "$verified" "$requested" "$nodes" "$ms" "$us" "$reps" >>results.tsv
    done <"rows$rank"
done
cat results.tsv
awk 'NR>1{a[$3]+=$4;b[$3]+=$5;c[$3]+=$7;d[$3]+=$8;r[$3]+=$9}
     END{for(x in a)print x,a[x],b[x],c[x],d[x],r[x]}' results.tsv|sort
