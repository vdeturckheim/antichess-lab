#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../../.."
dir=bench/c4gpu/front
for i in 14 15;do
  build/front/sweep 6 16384 12288 <"$dir/$i.tsv" >"build/front/$i.out" 2>"build/front/$i.csv"
  build/front/refine "$dir/$i.tsv" 6 <"build/front/$i.out" >"build/front/$i.next" 2>"build/front/$i.report"
  tail -1 "build/front/$i.csv"
  cat "build/front/$i.report"
done
