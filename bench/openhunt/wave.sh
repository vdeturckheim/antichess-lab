#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=build/hunt
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
read -ra cores <<< "${CORES:-0 1 2 3}"
if [[ $1 == worker ]]; then
  id=$2 slots=$3 bits=$4 scale=$5 slack=$6 side=$7 index=$8
  shift 8
  p=$(build/paths fen "$start" "$@")
  f=$d/$id/$index
  [[ -s $f.csv ]] && exit 0
  begin=$(date +%s%N)
  export TARGET_COLOR=$side BLACK_DEPTH=${DEPTH:-100} CLOSED_BITS=$bits DISCOUNT=${DISCOUNT:-1} MOVE_ORDER=${MOVE_ORDER:-9}
  unset REPACK DAG_ONLY DAG_OUT RESET_LAYER POOL
  if [[ $BLACK_DEPTH != 100 ]];then export RESET_LAYER=1;fi
  if [[ $side == black ]];then export REPACK=1 DAG_ONLY=1 DAG_OUT=$f.tmp.dag;fi
  /usr/bin/time -f %M -o "$f.rss" taskset -c "${cores[slot]}" build/contest/frozen "$slots" "$bits" "$scale" "$slack" "$f.json" <<<"$p" >"$f.out" 2>"$f.log"
  if [[ -s $f.tmp.dag ]];then
    if build/check-dag "$p" "$f.tmp.dag" >"$f.check";then
      mv "$f.tmp.dag" "$f.dag"
      echo "$f.dag $*" >"$f.row"
      echo "graph,$(cut -d, -f2 "$f.check"),$(cut -d, -f3- "$f.out")" >"$f.out.tmp"
      mv "$f.out.tmp" "$f.out"
    fi
  elif grep -Eq '^(win|loss),' "$f.out";then
    build/replay "$p" "$f.json" >"$f.check"
    diff <(cut -d, -f1-2 "$f.out") "$f.check"
    echo "$f.json $*" >"$f.row"
  fi
  echo "$id,$index,$side,$*,$(cat "$f.out"),$(cat "$f.rss"),$(($(date +%s%N)-begin))" >"$f.part"
  mv "$f.part" "$f.csv"
  exit 0
fi
id=$1
mkdir -p "$d/$id"
if [[ ${AUDIT:-0} == 1 ]];then
  awk 'NF&&!seen[$0]++{print ++n,$0}' | diff "$d/$id/list" -
  exit 0
fi
awk 'NF&&!seen[$0]++{print ++n,$0}' >"$d/$id/list"
xargs -r -P "${#cores[@]}" --process-slot-var=slot -L1 "$0" worker "$@" <"$d/$id/list"
while read -r i rest;do cat "$d/$id/$i.csv";done <"$d/$id/list" >"$d/$id/data"
