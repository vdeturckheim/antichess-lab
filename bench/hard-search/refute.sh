#!/usr/bin/env bash
# Exhaustive fourth-ply screen after one selected reply to each of three openings.
set -euo pipefail
export MODE=${MODE:-refute}
base=build/$MODE
case "$MODE" in
  refute) export TARGET_COLOR=white BLACK_DEPTH=96; slots=8000000; bits=18; solver=build/graft;;
  counter) export TARGET_COLOR=black BLACK_DEPTH=100; slots=30000000; bits=20; solver=build/graft-repair;;
  *) exit 1;;
esac
unset POOL REPACK
export CORES=${CORES:-'3 4 5 6'}
read -r -a cores <<< "$CORES"
if [[ ${1:-} == worker ]]; then
  id=$2 root=$3
  shift 3
  source=$(sed -n "${root}p" tests/harder.fen)
  p=$(build/paths fen "$source" "$@")
  prefix=$base/$id
  [[ -s $prefix.csv ]] && exit 0
  start=$(date +%s%N)
  taskset -c "${cores[$WORKER]}" "$solver" "$slots" "$bits" 6 0 "$prefix.json" <<<"$p" >"$prefix.tmp" 2>"$prefix.edges"
  if grep -qE '^(win|loss),' "$prefix.tmp"; then
    build/replay "$p" "$prefix.json" >"$prefix.replay"
    diff <(cut -d, -f1-2 "$prefix.tmp") "$prefix.replay"
  fi
  end=$(date +%s%N)
  echo "$id,$root,$*,$p,$(cat "$prefix.tmp"),$((end-start))" >"$prefix.partial"
  mv "$prefix.partial" "$prefix.csv"
  exit 0
fi
mkdir -p "$base"
if [[ $MODE == counter ]];then
  test -s build/refute/results.csv
  awk -F, 'NR>1 && $5!="win" && $5!="loss"{print $1,$2,$3}' build/refute/results.csv >"$base/inputs"
else
while read -r index first reply; do
  source=$(sed -n "${index}p" tests/harder.fen)
  build/paths moves "$source" "$reply" |while read -r second; do
    build/paths moves "$source" "$reply" "$second" |while read -r fourth; do
      echo "$first$reply$second$fourth $index $reply $second $fourth"
    done
  done
done >"$base/inputs" <<'LINES'
5 b2b4 c7c5
6 h2h3 g8h6
7 c2c3 e7e5
LINES
fi
wc -l "$base/inputs"
xargs -r -P "${#cores[@]}" --process-slot-var=WORKER -L1 "$0" worker <"$base/inputs"
echo 'key,row,prefix,fen,outcome,verified,expanded,stored,generated,hits,search_s,total_s,pn,dn,exclusions,elapsed_ns' >"$base/results.csv"
while read -r id rest;do cat "$base/$id.csv";done <"$base/inputs" >>"$base/results.csv"
awk -F, 'NR>1{n[$2]++; w[$2]+=($5=="win"); l[$2]+=($5=="loss")} END{for (k in n) print k,n[k],w[k],l[k]}' "$base/results.csv"
