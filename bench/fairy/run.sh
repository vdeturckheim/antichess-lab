#!/usr/bin/env bash
# Run from repo root on Linux. CSV goes to stdout.
set -euo pipefail
export LC_ALL=C
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
if [[ -z ${SOLVER:-} ]];then
  SOLVER=$d/solve
  "${CXX:-c++}" -std=c++23 -O3 -mcpu=native -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE \
    -DGUIDED_ORDER -DFAIRY_ORDER bench/hard-search/discount.cpp -o "$SOLVER"
fi
if [[ -z ${CHECK:-} ]];then
  CHECK=$d/check
  "${CXX:-c++}" -std=c++23 -O3 bench/hard-search/check-dag.cpp -o "$CHECK"
fi
"$SOLVER" --test
unset POOL WDL_ROOT_ONLY
export DISCOUNT=1 MOVE_ORDER=${SEED:-27} RESET_LAYER=1 REPACK=1 DAG_ONLY=1
export BLACK_DEPTH=24 CLOSED_BITS=17 DAG_OUT="$d/proof"
cap=${CAP:-1500000}
coproc ENGINE { exec "${FISH:-fairy-stockfish}"; }
send(){ echo "$*" >&"${ENGINE[1]}"; }
send uci
variant=0
while read -ru "${ENGINE[0]}" line;do
  if [[ $line == 'option name UCI_Variant '*antichess* ]];then variant=1;fi
  [[ $line == uciok ]] && break
done
((variant)) || { echo "Antichess engine required" >&2; exit 1; }
send setoption name UCI_Variant value antichess
send setoption name Use NNUE value false
send setoption name Hash value 16
send setoption name Threads value 1
send setoption name MultiPV value 5
send isready
while read -ru "${ENGINE[0]}" line;do [[ $line == readyok ]] && break;done
hints(){
  send ucinewgame
  send position fen "$1"
  send go nodes "${NODES:-10000}"
  while read -ru "${ENGINE[0]}" line;do
    echo "$line"
    [[ $line == bestmove* ]] && break
  done >"$d/uci"
  awk '/^info depth .* multipv .* pv /{n=$7;sub(/^.* pv /,"");p[n]=$0}
    /^bestmove /{best=$2}
    END{if(!best || !p[1])exit 1;print best;for(i=1;i<=5;i++)if(p[i])print p[i]}' <"$d/uci"
}
echo 'id,mode,seed,cap,status,total_us,hint_us,arcs,states,rank_calls,first_move'
i=0
while read -r id fen;do
  export TARGET_COLOR=${COLOR:-black}
  modes=(plain neural fairy)
  for offset in 0 1 2;do
    mode=${modes[$(((i+offset)%3))]}
    unset WDL_MODEL FAIRY_PV
    rm -f "$DAG_OUT"
    hint=0; first=-
    start=$(date +%s%N)
    if [[ $mode == neural ]];then export WDL_MODEL=bench/neural/model.txt;fi
    if [[ $mode == fairy ]];then
      export FAIRY_PV="$d/pv"
      hints "$fen" >"$d/pv"
      read -r first <"$d/pv"
      hint=$((($(date +%s%N)-start)/1000))
    fi
    out=$("$SOLVER" "$cap" 18 6 2 "$d/out.json" <<<"$fen" 2>"$d/log") || { cat "$d/log" >&2;exit 1; }
    status=unknown;states=0
    if [[ -s $DAG_OUT ]];then
      replay=$("$CHECK" "$fen" "$DAG_OUT")
      IFS=, read -r result _ states _ <<<"$replay"
      expected=loss
      if [[ "$fen" == *" ${TARGET_COLOR:0:1} "* ]];then expected=win;fi
      [[ $result == "$expected" ]]
      status=verified
    fi
    end=$(date +%s%N)
    if [[ -n ${SAVE:-} && $status == verified ]];then cp "$DAG_OUT" "$SAVE/$id.$mode.$MOVE_ORDER.dag";fi
    IFS=, read -r _ _ _ arcs _ <<<"$out"
    count=$(awk '$1=="#fairy"||$1=="#guidance"{n+=$2}END{print n+0}' "$d/log")
    echo "$id,$mode,$MOVE_ORDER,$cap,$status,$(((end-start)/1000)),$hint,$arcs,$states,$count,$first"
  done
  i=$((i+1))
done < "${INPUT:-bench/c4gpu/leaves/sample.txt}"
send quit
