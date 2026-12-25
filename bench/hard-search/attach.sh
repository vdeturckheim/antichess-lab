#!/usr/bin/env bash
# Reconstruct a fixed cut and try reaching any already verified state.
set -euo pipefail
s=bench/hard-search
tag=$1
depth=$2
cap=$3
shift 3
for key in "$@";do
  p=(c7c5 b4c5 a7a5 c5c6 b8c6 "$key")
  root=$(build/paths fen "$(sed -n 5p tests/harder.fen)" "${p[@]}")
  d=build/connected-$tag-$key
  mkdir -p "$d"
  if [[ -f $s/joins/$tag-$key.plan.gz ]];then
    gzip -dc "$s/joins/$tag-$key.plan.gz" >"$d/input"
  elif [[ ! -s $d/input ]];then
    cp "build/focus-$key.plan" "$d/input"
  fi
  /usr/bin/time -o "$d/time" -f '%M,%e' build/contest/attach "$root" "$d" "$depth" "$cap" <"$d/input" >"$d/data" 2>"$d/status"
  while IFS=, read -r i calls cost path;do
    ((cost>0)) || continue
    read -r -a nodes <<<"$path"
    fen=$(build/paths fen "$root" "${nodes[@]}")
    file=$d/$i.json
    build/replay "$fen" "$file" >"$d/$i.replay"
    test "$(cat "$d/$i.replay")" = "win,$cost"
    echo "$file ${p[*]} $path" >"$d/$i.row"
  done <"$d/data"
  cat "$d/status" "$d/time"
  awk -F, '$3>0{print $1,$3}' "$d/data"
done
