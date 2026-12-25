#!/usr/bin/env bash
set -euo pipefail
d=build/comparison
mkdir -p "$d"
exec 9>build/five/worker.lock
flock 9
export OMP_NUM_THREADS=20
for name in "$@"; do
  for mode in five graph bitmap;do
    dest="$d/$name-$mode"
    if [[ -s $dest.csv ]];then continue;fi
    unset FIVE_MASK
    bin=build/five/$mode
    if [[ "$mode" == bitmap ]];then export FIVE_MASK=1;bin=build/five/graph;fi
    "$bin" "$name" "$d/temp.i16" >"$dest.tmp" 2>"$dest.log"
    sha256sum "$d/temp.i16" |cut -d' ' -f1 >"$dest.hash"
    if [[ "$mode" != five ]];then
      cmp "$dest.hash" "$d/$name-five.hash"
      cmp "$dest.tmp" "$d/$name-five.csv"
    fi
    mv "$dest.tmp" "$dest.csv"
    rm "$d/temp.i16"
    cat "$dest.log"
  done
done
