#!/usr/bin/env bash
# Requires completed recycle.sh, pool-test.sh, retry.sh and shortcut runs.
set -euo pipefail
echo 'prefix,outcome,verified,expanded,stored,generated,hits,search_s,total_s,pn,dn,exclusions,imports,shortcuts,collections,lives,expansions_at_collection'
for f in build/runs/repack-{nf3,b4,h3,c3} build/{graft,cold}-b4 build/retry-{g1h3,c1a3,d2d3,g2g3,g2g4} build/repair-g1h3; do
  test -s "$f.csv"
  if grep -Eq '^(win|loss),' "$f.csv";then diff <(cut -d, -f1-2 "$f.csv") "$f.replay";fi
  stats=$(awk '$1=="#imports"{hits=$2}
    $1=="#shortcuts"{shortcuts=$2}
    $1=="#repacked"{live=live sep $3;work=work sep $4;sep=" ";count++}
    END{print (hits+0) "," (shortcuts+0) "," (count+0) "," live "," work}' "$f.edges")
  echo "${f##*/},$(cat "$f.csv"),$stats"
done
