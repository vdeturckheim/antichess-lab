#!/usr/bin/env bash
# Native algorithms on the same 16 positions with a common slot budget.
# Different slot sizes. Include RSS, wall-clock and standalone replay time.
set -euo pipefail
study=bench/hard-search
d=build/contest
export CORES=${CORES:-'0 1 2 3 4 5 6 7'}
read -r -a cores <<< "$CORES"
if [[ ${1:-} == worker ]];then
  mode=$2 key=$3 row=$4
  shift 4
  name=$d/$mode-$key
  [[ -s $name.csv ]] && exit 0
  fen=$(build/paths fen "$(sed -n "${row}p" tests/harder.fen)" "$@")
  export TARGET_COLOR=black BLACK_DEPTH=100
  unset RESET_LAYER REPACK POOL
  case "$mode" in
    dag) solver=$d/dag; scale=6; slack=0;;
    reset) solver=$d/dag; scale=6; slack=2; export RESET_LAYER=1 BLACK_DEPTH=28;;
    tree) solver=build/graft-repair; scale=6; slack=0;;
    heavy) solver=build/graft-repair; scale=9; slack=2;;
    *) exit 1;;
  esac
  start=$(date +%s%N)
  /usr/bin/time -f %M -o "$name.rss" taskset -c "${cores[$WORKER]}" "$solver" 200000000 23 "$scale" "$slack" "$name.json" <<<"$fen" >"$name.tmp" 2>"$name.edges"
  before=$(date +%s%N)
  replay=0
  if grep -Eq '^(win|loss),' "$name.tmp";then
    build/replay "$fen" "$name.json" >"$name.replay"
    diff <(cut -d, -f1-2 "$name.tmp") "$name.replay"
    replay=$(($(date +%s%N)-before))
  fi
  elapsed=$(($(date +%s%N)-start))
  line=$(awk -F, 'NF==11{print $0 ",0";next}NF==12{print;next}{exit 1}' "$name.tmp")
  echo "$mode,$key,$fen,$line,$(cat "$name.rss"),$replay,$elapsed" >"$name.part"
  mv "$name.part" "$name.csv"
  exit 0
fi
mkdir -p "$d"
c++ -O3 -mcpu=native -std=c++23 bench/frontier/dag.cpp -o "$d/dag"
for mode in reset tree dag heavy;do
  awk -v m="$mode" '{print m,$0}' "$study/contest.lines" |xargs -r -P "${#cores[@]}" --process-slot-var=WORKER -L1 "$0" worker
done
echo 'mode,key,fen,outcome,verified,expanded,stored,generated,hits,search_s,total_s,pn,dn,exclusions,visits,rss_kib,replay_ns,elapsed_ns' >"$d/results.csv"
LC_ALL=C cat "$d"/{reset,tree,dag,heavy}-*.csv >>"$d/results.csv"
