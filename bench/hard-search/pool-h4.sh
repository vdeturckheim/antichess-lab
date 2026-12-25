#!/usr/bin/env bash
# Test coverage sensitivity on the 56 verified leaves from h4-Bh6.
set -euo pipefail
study=bench/hard-search
fen=$(sed -n 4p tests/harder.fen)
export BLACK_DEPTH=72
unset REPACK
report=build/pool4.csv
echo 'mode,leaves,trial,outcome,verified,expanded,stored,generated,hits,search_s,total_s,pn,dn,exclusions,imports' >"$report"
for mode in cold full omit-small omit-large;do
  name=build/pool4-$mode
  unset POOL
  count=0
  if [[ $mode != cold ]];then
    # Omit a cheap subproof after 3.gxh6 or the most expensive worker
    # after 7.c5. These choices are based on measured search work.
    awk -v mode="$mode" 'mode=="omit-small" && NF==5{next}
                          mode=="omit-large" && NF==13 && $NF=="c4c5"{next}{print}' "$study/pool4.rows" >"$name.include"
    count=$(wc -l <"$name.include")
    "$study/pool.sh" 4 "$name" 22 "$name.include"
    export POOL=$name.bin
  fi
  for trial in 1 2 3;do
    taskset -c 19 build/graft 20000000 20 6 0 "$name.json" <<<"$fen" >"$name.csv" 2>"$name.edges"
    if grep -q '^win,' "$name.csv"; then
      build/replay "$fen" "$name.json" >"$name.replay"
      diff <(cut -d, -f1-2 "$name.csv") "$name.replay"
    fi
    echo "$mode,$count,$trial,$(cat "$name.csv"),$(awk '$1=="#imports"{print $2}' "$name.edges")" >>"$report"
  done
done
cat "$report"
