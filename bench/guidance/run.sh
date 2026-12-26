#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
export LC_ALL=C
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
flags=(-std=c++23 -O3 -DHARD_SEED -DHARD_CLOSED)
model=${MODEL:-bench/neural/model.txt}
if [[ -z ${CONTROL_ONLY:-} ]];then
  flags+=(-DGUIDED_ORDER)
  test -s "$model"
fi
"${CXX:-c++}" "${flags[@]}" bench/hard-search/discount.cpp -o "$d/solve"
"${CXX:-c++}" -O3 -std=c++23 bench/hard-search/check-dag.cpp -o "$d/check"
unset POOL
export TARGET_COLOR=black DISCOUNT=1 MOVE_ORDER=${PERMUTATION:-27} RESET_LAYER=1 REPACK=1 DAG_ONLY=1
export BLACK_DEPTH=24 CLOSED_BITS=17 DAG_OUT="$d/proof"
cap=${CAP:-150000}
echo "id,mode,arc_limit,status,elapsed_us,arcs,expanded,states,ranked,evaluated"
while read -r id fen;do
  modes=(plain root reset)
  for offset in 0 1 2;do
    mode=${modes[$(((id+offset)%3))]}
    unset WDL_MODEL WDL_ROOT_ONLY
    if [[ $mode != plain ]];then
      [[ -z ${CONTROL_ONLY:-} ]] || continue
      export WDL_MODEL="$model"
    fi
    if [[ $mode == root ]];then export WDL_ROOT_ONLY=1;fi
    rm -f "$DAG_OUT"
    start=$(date +%s%N)
    if ! out=$("$d/solve" "$cap" 18 6 2 "$d/out.json" <<<"$fen" 2>"$d/log");then
      cat "$d/log" >&2;exit 1
    fi
    status=unknown;states=0
    if [[ -s $DAG_OUT ]];then
      replay=$("$d/check" "$fen" "$DAG_OUT")
      IFS=, read -r result _ states _ <<<"$replay"
      [[ "$fen" == *' b '* && $result == win || "$fen" == *' w '* && $result == loss ]]
      status=verified
    fi
    end=$(date +%s%N)
    IFS=, read -r _ _ expanded arcs _ <<<"$out"
    counts=$(awk '$1=="#guidance" {print $2","$3}' "$d/log")
    echo "$id,$mode,$cap,$status,$(((end-start)/1000)),$arcs,$expanded,$states,${counts:-0,0}"
  done
done < "${INPUT:-bench/c4gpu/leaves/sample.txt}"
