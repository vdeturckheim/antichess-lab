#!/usr/bin/env bash
# Split every fixed Black move into every legal White response.
set -euo pipefail
study=bench/hard-search
export CORES=${CORES:-'4 5 10'}
read -r -a cores <<< "$CORES"
export TARGET_COLOR=black
if [[ ${WHITE_PROBE:-0} == 1 ]];then export TARGET_COLOR=white;fi
if [[ ${PLAIN:-0} == 1 ]];then
  export BLACK_DEPTH=100
  unset RESET_LAYER
else
  export BLACK_DEPTH=${QUIET_LIMIT:-28} RESET_LAYER=1
fi
if [[ $1 == worker ]];then
  dir=$2 slots=$3 bits=$4 scale=$5 slack=$6 id=$7 index=$8
  shift 8
  fen=$(build/paths fen "$(sed -n "${index}p" tests/harder.fen)" "$@")
  file=$dir/$id
  [[ -s $file.csv ]] && exit 0
  start=$(date +%s%N)
  if [[ ${CERT_DAG:-0} == 1 ]];then export DAG_OUT="$file.dag.tmp";fi
  /usr/bin/time -f %M -o "$file.rss" taskset -c "${cores[$WORKER]}" "${SOLVER:-build/contest/dag}" "$slots" "$bits" "$scale" "$slack" "$file.json" <<<"$fen" >"$file.tmp" 2>"$file.edges"
  if [[ ${CERT_DAG:-0} == 1 && -f $file.dag.tmp ]]; then
    if build/check-dag "$fen" "$file.dag.tmp" >"$file.dag.replay";then
      mv "$file.dag.tmp" "$file.dag"
      if grep -q '^rejected,' "$file.tmp";then
        echo "$file.dag $*" >"$file.row"
        echo "graph,$(cut -d, -f2 "$file.dag.replay"),$(cut -d, -f3- "$file.tmp")" >"$file.dag.result"
        mv "$file.dag.result" "$file.tmp"
      fi
    fi
  fi
  if [[ $TARGET_COLOR == white ]] && grep -q '^loss,' "$file.tmp";then
    build/replay "$fen" "$file.json" >"$file.replay"
    diff <(cut -d, -f1-2 "$file.tmp") "$file.replay"
    echo "! $*" >"$file.ban"
  elif grep -q '^win,' "$file.tmp";then
    build/replay "$fen" "$file.json" >"$file.replay"
    diff <(cut -d, -f1-2 "$file.tmp") "$file.replay"
    echo "$file.json $*" >"$file.row"
  fi
  echo "$id,$index,$*,$(cat "$file.tmp"),$(cat "$file.rss"),$(($(date +%s%N)-start))" >"$file.part"
  mv "$file.part" "$file.csv"
  exit 0
fi
dir=build/split-$1
if [[ ${AUDIT:-0} == 1 ]];then original=$dir;dir=build/audit-split-$1;fi
study=${FOCUS_INPUTS:-$study}
slots=$2 bits=$3 scale=$4 slack=$5
mkdir -p "$dir"
if [[ ${DIRECT:-0} == 1 ]];then
  awk '!seen[$0]++{print ++n,$0}' "${LINES:-$study/${LIST:-$1}.lines}" >"$dir/inputs"
elif [[ -n ${FROM:-} ]];then
  awk -F, '$4=="unknown" {print ++n,$2,$3}' "build/split-$FROM/results.csv" >"$dir/inputs"
else
while read -r index prefix;do
  read -r -a path <<<"$prefix"
  fen=$(sed -n "${index}p" tests/harder.fen)
  build/paths moves "$fen" "${path[@]}" |while read -r move; do echo "$index $prefix $move";done
done <"$study/$1.lines" |awk '!seen[$0]++{print ++n,$0}' >"$dir/inputs"
fi
if [[ ${AUDIT:-0} == 1 ]];then
  diff "$original/inputs" "$dir/inputs"
  exit 0
fi
xargs -r -P "${#cores[@]}" --process-slot-var=WORKER -L1 "$0" worker "$dir" "$slots" "$bits" "$scale" "$slack" <"$dir/inputs"
echo 'id,row,prefix,outcome,verified,expanded,stored,generated,hits,search_s,total_s,pn,dn,exclusions,visits,rss_kib,elapsed_ns' >"$dir/results.csv"
while read -r id rest;do cat "$dir/$id.csv";done <"$dir/inputs" >>"$dir/results.csv"
awk -F, 'NR>1{n++;w+=($4=="win")}END{print w,n}' "$dir/results.csv"
