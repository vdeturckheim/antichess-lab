#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
c++ -std=c++23 -O3 human/study.cpp -o "$d/study"
echo 'opening,reply,nodes,distinct_decisions,max_decisions,max_plies'
run(){
  local fen=$1 name=$2 file=${3:-}
  gzip -dc "$file" > "$d/game"
  echo -n "$name,"
  "$d/study" "$fen" "$d/game"
}
i=0
for name in e4 d4 d3;do
  i=$((i+1))
  run "$(sed -n "${i}p" tests/openings.fen)" "$name" "human/proofs/$name.json.gz"
done
i=0
for name in Nc3 Nf3 f4 h4;do
  i=$((i+1))
  dir=bench/hard-search/proofs
  if [[ $name = Nc3 ]];then dir=bench/results/pressure;fi
  run "$(sed -n "${i}p" tests/harder.fen)" "$name" "$dir/$name.json.gz"
done
