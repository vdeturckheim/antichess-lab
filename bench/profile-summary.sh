#!/usr/bin/env bash
set -eu
d=build/profile
out=${1:-build/profile/results}
mkdir -p "$out"
cp "$d"/{cpu-240,negamax-240,negamax-48,negamax-8,split-240,split-48,split-8,latency}.csv "$out/"
# Nsight Compute 2025.3 details CSV. Keep numeric metrics, omitting process
# metadata, rule descriptions and the target program's stdout.
{
 echo 'case,metric,unit,value'
 for name in grid capped slice tickets wide batch endgame full-metrics reduced-metrics split-metrics ticket-metrics; do
   awk -F'"' -v id="$name" 'BEGIN{OFS=","} /^"0"/ && $26!="" && ($30 ~ /^[0-9.]+$/ || $30=="n/a"){print id,$26,$28,$30;n++} END{if(!n)exit 1}' "$d/$name.csv"
 done
} >"$out/counters.csv"
for mode in negamax split; do
  grep -E '^([0-9]|Time )' "$d/$mode.txt" >"$out/$mode-systems.txt"
done
# Require identical work across the two scheduling implementations on
# this fixed ladder, including proof sizes. Elapsed time may differ.
awk -F, '
  NF!=12 || $6!=FNR-1 || $7!="W" || $12<=0 {exit 1}
  {key=$9 FS $10 FS $11 FS $12}
  NR==FNR {work[FNR]=key}
  key!=work[FNR] {exit 1}
  END {if(NR!=6*19)exit 1}
' "$out"/{negamax,split}-{240,48,8}.csv
