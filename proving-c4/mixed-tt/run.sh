#!/usr/bin/env bash
# Run from anywhere in antichess-lab. CORES is a space-separated affinity list.
set -euo pipefail
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
cd "$here/../.."
out=${OUT:-build/paired-tt}
mkdir -p "$out"
flags=(-std=c++23 -O3 -mcpu=native -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE)
cxx=${CXX:-c++}
"$cxx" -std=c++23 -O3 bench/hard-search/check-dag.cpp -o "$out/check"
for mode in base mixed;do
  extra=()
  if [[ $mode == mixed ]];then extra=(-DANTICHESS_MIXED_TT);fi
  "$cxx" "${flags[@]}" "${extra[@]}" bench/hard-search/discount.cpp -o "$out/$mode"
  "$out/$mode" --test
  "$cxx" "${flags[@]}" "${extra[@]}" "$here/probe.cpp" -o "$out/probe-$mode"
  "$out/probe-$mode"
done
unset POOL
export TARGET_COLOR=black BLACK_DEPTH=24 CLOSED_BITS=22 MOVE_ORDER=0 RESET_LAYER=1 DISCOUNT=1 DAG_ONLY=1 REPACK=1
read -ra cores <<< "${CORES:-0}"
run(){
  local worker=$1 core=${cores[$1]} id moves fen order mode pair tag begin stop stats dag
  while IFS=$'\t' read -r id moves fen;do
    (( (id-1) % ${#cores[@]} == worker )) || continue
    for pair in 1 2;do
      order="base mixed"
      if ((pair == 2));then order="mixed base";fi
      for mode in $order;do
        tag="$out/$id-$pair-$mode"
        dag=$tag.dag
        rm -f "$dag"
        begin=$(date +%s%N)
        DAG_OUT="$dag" /usr/bin/time -f %M -o "$tag.rss" taskset -c "$core" "$out/$mode" 228000000 22 5 3 "$tag.json" <<<"$fen" >"$tag.raw" 2>"$tag.log"
        stats=unknown,0,0,0,0,0
        if [[ -s $dag ]];then
          stats=$(taskset -c "$core" "$out/check" "$fen" "$dag")
          [[ $stats == loss,* ]]
        else
          grep -q '^unknown,' "$tag.raw"
        fi
        stop=$(date +%s%N)
        echo "$id,$pair,$mode,$core,$stats,$(cut -d, -f3- "$tag.raw"),$(cat "$tag.rss"),$((stop-begin))" >"$tag.row"
      done
    done
  done < "$here/positions.tsv"
}
pids=()
for slot in "${!cores[@]}";do run "$slot" & pids+=("$!");done
for pid in "${pids[@]}";do wait "$pid";done
{
  echo 'id,pair,variant,cpu,replay,expanded_tree,states,choices,max_plies,quiet_bound,expanded,arcs,generated,hits,search_s,solver_s,pn,dn,cut,visits,rss_kib,elapsed_ns'
  cat "$out"/[1-6]-[12]-{base,mixed}.row | sort -t, -k1,1n -k2,2n -k3,3
} | tee "$out/results.csv"
