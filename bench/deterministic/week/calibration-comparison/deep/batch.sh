#!/usr/bin/env bash
set -euo pipefail
folder=$1
mkdir "$folder"
for t in 0 1;do
  (
    awk -v s="$t" -v n="$3" '{for(p=0;p<=16;p+=16)print $1,n,p,p==0?0:4,s}' "$2" >"$folder/$t.in"
    /usr/bin/time -f '%e %U %M' -o "$folder/$t.time" ./trace "$folder/$t.metrics" <"$folder/$t.in" >"$folder/$t.proofs" 2>"$folder/$t.path"
  ) &
  ids[$t]=$!
done
wait "${ids[0]}"
wait "${ids[1]}"
