#!/usr/bin/env bash
# Repeat four external trials or verify the original workers' files.
set -euo pipefail
s=bench/hard-search
d=build/relay17
mkdir -p "$d"
if [[ ${1:-} != replay ]];then
  LINES=$s/relay17.lines SOLVER=build/contest/wide QUIET_LIMIT=17 DIRECT=1 "$s/splitdag.sh" relay17 180000000 21 9 3
  cp build/split-relay17/{3,4}.json "$d/"
fi
for i in 3 4;do
  read -r row prefix < <(sed -n "${i}p" "$s/relay17.lines")
  read -r -a args <<<"$prefix"
  fen=$(build/paths fen "$(sed -n "${row}p" tests/harder.fen)" "${args[@]}")
  path=$d/$i.json
  build/replay "$fen" "$path" >"$d/$i.replay"
  diff "$d/$i.replay" <(sed -n "$((i+1))p" "$s/branch17.csv" |cut -d, -f3-4)
  echo "$path $prefix" >"$d/$i.row"
done
