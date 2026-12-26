#!/usr/bin/env bash
# Run genuinely held-out, frozen scores from the larger corpus on a new
# move order. Search and replay every dispatched job. No cross-arm reuse.
set -euo pipefail
out=${1:?new output directory}
mkdir "$out"
out=$(realpath "$out")
d=bench/learn-cost
awk -F'\t' '$1=="mustwin"&&!seen[$2]++{print ++n,$2}' proving-c4/rc1/{e5/ba4,h5/rc8,h4}/frontier.tsv >"$out/tasks"
c++ -O3 -std=c++23 -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE bench/hard-search/discount.cpp -o "$out/search"
c++ -O3 -std=c++23 bench/hard-search/check-dag.cpp -o "$out/check"
c++ -O3 -std=c++23 "$d/learn.cpp" -o "$out/learn"
"$out/learn" "$d/first.csv" "$out/scores" <"$out/tasks" >"$out/metrics"
if [[ ${COMPARE_WDL:-0} == 1 ]];then
  c++ -O3 -std=c++23 -DCOST_WDL "$d/learn.cpp" -o "$out/augmented"
  "$out/augmented" "$d/first.csv" "$out/extra" <"$out/tasks" >"$out/extra-metrics"
  awk -F, 'NR==FNR{score[$1]=$4;fold[$1]=$2;next} !($1 in score)||fold[$1]!=$2{exit 1} {print $1","$2","$3","$4","(FNR==1?"augmented_log10_slots":score[$1])}' "$out/extra" "$out/scores" >"$out/merged"
  mv "$out/merged" "$out/scores"
fi
export TARGET_COLOR=black RESET_LAYER=1 REPACK=1 DAG_ONLY=1 CLOSED_BITS=16
export BLACK_DEPTH=23 MOVE_ORDER=${SEARCH_SEED:-89} DISCOUNT=2 LC_ALL=C
unset POOL
echo fold,arm,id,cap,slots,proof_states >"$out/live.csv"
echo fold,arm,start_ns,stop_ns >"$out/timing.csv"
for fold in 0 1 2 3 4;do
 arms=(4 5)
 if (( fold%2 )); then arms=(5 4);fi
 for col in "${arms[@]}";do
   arm=learned
   if (( col==5 ));then arm=offer;fi
   if [[ $col == 5 && ${COMPARE_WDL:-0} == 1 ]];then arm=augmented;fi
   start=$(date +%s%N)
   dir="$out/$fold-$arm"
   mkdir "$dir"
   awk -F, -v f="$fold" 'NR>1&&$2==f' "$out/scores" | sort -t, -k"$col,$col"g -k1,1n >"$dir/order"
   awk 'NR==FNR{id[$1]=$0;next}{split($0,x,",");print id[x[1]]}' "$out/tasks" "$dir/order" >"$dir/jobs"
   left=2000000
   while read -r id fen;do
     if (( left<100 ));then break;fi
     cap=100000
     if (( left<cap ));then cap=$left;fi
     f="$dir/$id"
     export DAG_OUT="$f.dag"
     "$out/search" "$cap" 18 6 2 "$f.json" <<<"$fen" >"$f.csv" 2>"$f.log"
     IFS=, read -r _ _ _ slots rest <"$f.csv"
     (( slots>0 && slots<=cap ))
     left=$((left-slots))
     proof=0
     if [[ -f "$DAG_OUT" ]] && "$out/check" "$fen" "$DAG_OUT" >"$f.ok" 2>"$f.err";then
       IFS=, read -r tag _ proof rest <"$f.ok"
       [[ "$tag" == win && "$fen" == *' b '* ]]
     fi
     echo "$fold,$arm,$id,$cap,$slots,$proof" >>"$out/live.csv"
   done <"$dir/jobs"
   echo "$fold,$arm,$start,$(date +%s%N)" >>"$out/timing.csv"
 done
done
