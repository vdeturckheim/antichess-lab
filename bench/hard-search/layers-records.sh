#!/usr/bin/env bash
set -euo pipefail
for name in g8h6 h7h3 c6b4;do echo "$name,$(cat build/compare9-$name.csv)";done >build/compare9.csv
{
  echo 'branch,outcome,verified,expanded,stored,generated,hits,search_s,total_s,pn,dn,exclusions'
  cat build/compare9.csv build/direct.csv
} >build/choice.csv
{
  echo "wave,$(head -1 build/split-king/results.csv)"
  for group in "$@";do
    awk -v group="$group" 'NR>1{print group "," $0}' "build/split-$group/results.csv"
  done
} >build/waves.csv
