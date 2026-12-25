#!/usr/bin/env bash
# Snapshot only completed runs. Prefix jobs are labeled by their UCI paths.
set -euo pipefail
echo 'row,slots,bits,scale,slack,black_depth,prefix,outcome,verified,expanded,stored,generated,hits,search_s,total_s,pn,dn,exclusions'
for record in build/runs/[0-9]*.csv;do
  test -s "$record" || continue
  base=${record##*/}
  IFS=- read -r row slots bits scale slack mode moves <<< "${base%.csv}"
  if [[ $mode =~ ^b[0-9]+$ ]]; then depth=${mode#b};else depth=0;moves="${mode}${moves:+-$moves}";fi
  if grep -Eq '^(win|loss),' "$record"; then
     test -s "${record%.csv}.replay" || continue
  fi
  line=$(awk -F, 'NF==10{print $0 ",0";next} NF==11{print;next} {exit 1}' "$record")
  printf '%s,%s,%s,%s,%s,%s,%s,%s\n' "$row" "$slots" "$bits" "$scale" "$slack" "$depth" "${moves//-/ }" "$line"
done
