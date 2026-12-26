#!/usr/bin/env bash
set -euo pipefail
d=build/knight
export LC_ALL=C
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
if [[ $1 == worker ]];then
  shift
  id=$1
  shift
  read -ra cores <<< "${CORES:-0 1 2 3}"
  build/paths fen "$start" "$@" |taskset -c "${cores[slot]}" "$d/rank" 31600000 20 9 0 |sort -k2n -k4n -k1 >"$d/score$id"
  exit
fi
read -ra cores <<< "${CORES:-0 1 2 3}"
xargs -P "${#cores[@]}" --process-slot-var=slot -L1 "$0" worker <"$d/kTwo/list"
