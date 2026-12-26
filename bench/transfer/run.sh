#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export LC_ALL=C
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
cxx=${CXX:-c++}
flags=(-O3 -std=c++23)
"$cxx" "${flags[@]}" tests/replies.cpp -o "$d/generate"
"$cxx" "${flags[@]}" -DHARD_SEED -DHARD_CLOSED bench/hard-search/discount.cpp -o "$d/solve"
"$cxx" "${flags[@]}" bench/hard-search/check-dag.cpp -o "$d/check"
seed=${SEED:-20261225}
cap=${CAP:-350000}
"$d/generate" "$seed" 3 | grep -E '^(b1c3|g1f3|f2f4|h2h4|b2b4|h2h3|c2c4)' >"$d/inputs"
test "$(wc -l <"$d/inputs")" = 140
unset POOL
export BLACK_DEPTH=24 MOVE_ORDER=27 TARGET_COLOR=black RESET_LAYER=1 CLOSED_BITS=17 REPACK=1 DAG_ONLY=1
export DAG_OUT="$d/out.dag"
echo 'seed,cap,path,divisor,order,status,ms,expanded,arcs,states'
i=0
while IFS=$'\t' read -r path fen; do
  order=(1 3)
  if (( i++ % 2 ));then order=(3 1);fi
  j=0
  for k in "${order[@]}";do
    rm -f "$DAG_OUT"
    start=$(date +%s%N)
    result=$(DISCOUNT=$k "$d/solve" "$cap" 18 6 2 "$d/out.json" <<<"$fen" 2>"$d/log") || { cat "$d/log" >&2;exit 1; }
    status=unknown;states=0
    if [[ -s $DAG_OUT ]];then
      replay=$("$d/check" "$fen" "$DAG_OUT")
      IFS=, read -r status _ states _ <<<"$replay"
      test "$status" = win
    fi
    end=$(date +%s%N)
    IFS=, read -r _ _ expanded arcs _ <<<"$result"
    echo "$seed,$cap,$path,$k,$((++j)),$status,$(((end-start)/1000000)),$expanded,$arcs,$states"
  done
done <"$d/inputs"
