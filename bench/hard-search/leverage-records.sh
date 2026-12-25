#!/usr/bin/env bash
# Summarize branch selection and independently verified outputs.
set -euo pipefail
{
  echo 'round,move,rank,contribution,occurrences,cost,path'
  for d in build/leverage build/leverage2;do
    for m in g1h3 g2g4 g2g3;do
      awk -v d="${d##*/}" -v m="$m" '{printf "%s,%s,%d,%s,%s,%s,",d,m,NR,$1,$2,$3;for(i=4;i<=NF;i++)printf "%s%s",i==4?"":" ",$i;print ""}' "$d/$m.rank"
    done
  done
} >build/ranks.csv
{
  echo 'round,move,verified_fragments,unique_states,verified_nodes,peak_rss_kib,merge_s'
  for d in build/leverage build/leverage2;do
    for m in g1h3 g2g4 g2g3;do
      summary=$(cat "$d/$m.summary")
      test "$(cat "$d/$m.replay")" = "win,${summary##*,}"
      echo "${d##*/},$m,$summary,$(cat "$d/$m.time")"
    done
  done
} >build/leverage-summary.csv
