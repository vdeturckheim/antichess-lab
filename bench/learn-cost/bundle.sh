#!/usr/bin/env bash
# Concatenate successful strategy streams in live.csv order.
set -euo pipefail
out=${1:?live output directory}
{
  read -r header
  while IFS=, read -r fold arm id cap slots proof;do
    if (( proof>0 )); then
      printf '%s\t%s\t%s\t' "$fold" "$arm" "$id"
      paste -sd, "$out/$fold-$arm/$id.dag"
    fi
  done
} <"$out/live.csv" | gzip -n -9 >"$out/choices.tsv.gz"
