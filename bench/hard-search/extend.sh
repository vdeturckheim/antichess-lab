#!/usr/bin/env bash
# At each unresolved Black position, prefer a move with a high ratio
# of proof to disproof for White. This is only a scheduling heuristic.
set -euo pipefail
while read -r index prefix; do
  path=${prefix// /-}
  best=
  max=0
  for file in build/runs/"$index"-*-b[0-9]*-"$path".csv; do
    [[ -s "$file" ]] || continue
    key=${file#*-b[0-9]*-}
    [[ ${key%.csv} == "$path" ]] || continue
    IFS=, read -r outcome checked expanded rest <"$file"
    if [[ $outcome == "unknown" ]] && ((expanded > max)); then
      max=$expanded
      best=${file%.csv}.edges
    fi
  done
  [[ -n "$best" ]] || continue
  move=$(awk '$1 !~ /^#/ && $3>0 && $3<1000000000 && $2>0{
       score=$2/$3
       if(score>most){most=score;choice=$1}
     } END{print choice}' "$best")
  if [[ -n "$move" ]]; then echo "$index $prefix $move"; fi
done
