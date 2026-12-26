#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=build/knight
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
read -ra cores <<< "${CORES:-0 1 2 3}"
if [[ $1 == worker ]];then
  batch=$2
  options=("${@:3:6}")
  idx=$9
  shift 9
  f=$d/$batch/$idx
  if [[ -s "$f.csv" ]];then exit 0;fi
  fen=$(build/paths fen "$start" "$@")
  begin=$(date +%s%N)
  /usr/bin/time -f %M -o "$f.rss" taskset -c "${cores[slot]}" "$d/harvest" "${options[@]}" "$f" <<<"$fen" >"$f.out" 2>"$f.log"
  : >"$f.rows"
  : >"$f.open"
  : >"$f.verified"
  while read -r file tail;do
    if [[ $file == '?' ]];then
      echo "$* $tail" >>"$f.open"
      continue
    fi
    child=$(build/paths fen "$fen" $tail)
    if result=$("$d/check" "$child" "$file");then
      [[ $result == win,* ]]
      path="$*"
      if [[ $tail ]];then path+=" $tail";fi
      echo "$file $path" >>"$f.rows"
      printf '%s\twhite\t%s\t%s\n' "${file#$d/}" "$(cut -d, -f2 <<<"$result")" "$path" >>"$f.verified"
    else
      echo "$* $tail" >>"$f.open"
    fi
  done <"$f.out"
  read -r label expanded stored generated visits <"$f.log"
  test "$label" = '#search'
  echo "$batch,$idx,$*,$expanded,$stored,$generated,$visits,$(wc -l <"$f.rows"),$(wc -l <"$f.open"),$(cat "$f.rss"),$(($(date +%s%N)-begin))" >"$f.part"
  mv "$f.rows" "$f.row"
  mv "$f.part" "$f.csv"
  exit
fi
batch=$1
mkdir -p "$d/$batch"
if [[ ${AUDIT:-0} == 1 ]];then
  awk 'NF&&!seen[$0]++{print ++n,$0}' |diff "$d/$batch/list" -
  exit
fi
awk 'NF&&!seen[$0]++{print ++n,$0}' >"$d/$batch/list"
xargs -r -P "${#cores[@]}" --process-slot-var=slot -L1 "$0" worker "$@" <"$d/$batch/list"
for field in csv open verified;do
  while read -r idx rest;do cat "$d/$batch/$idx.$field";done <"$d/$batch/list" >"$d/$batch/$field"
done
