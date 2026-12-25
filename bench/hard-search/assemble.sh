#!/usr/bin/env bash
# Collect successful leaves for one root. If any White defense lacks a
# complete strategy, emit the corresponding gaps instead of a certificate.
set -euo pipefail
index=$1
shift
dir=build/runs
name="$dir/combined-$index"
fen=$(sed -n "${index}p" tests/harder.fen)
{
  cat "$dir/$index"-*.row
  # Only White wins from a separate successful replay invalidate a choice.
  for file in "$dir/$index"-*-b*-*.replay; do
    if [[ -s "$file" ]] && grep -q '^loss,' "$file"; then
      moves=${file#*-b[0-9]*-}
      moves=${moves%.replay}
      echo "! ${moves//-/ }"
    fi
  done
  for list in "$@"; do
    awk -v n="$index" '$1==n{$1="?";print}' "$list"
  done
} | build/paths select "$fen" >"$name.plan"
awk -v n="$index" '$1=="?"{$1=n;print}' "$name.plan" >"$name.todo"
if [[ -s "$name.todo" ]];then
  wc -l "$name.todo" "$name.plan"
else
  build/paths join "$fen" <"$name.plan" >"$name.part"
  build/replay "$fen" "$name.part" |tee "$name.replay"
  mv "$name.part" "$name.json"
fi
