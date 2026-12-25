#!/usr/bin/env bash
# Reconstruct alternatives at the 9.d3 branch with independently solved
# sibling trees. Start after waves.sh with the ordinary cold results only.
set -euo pipefail
fen=$(sed -n 5p tests/harder.fen)
pre=(c7c5 b4c5 a7a5 c5c6 b8c6 g1h3)
line=(g7g5 h3g5 d8c7 g5f7 c7h2 h1h2 e8f7 h2h7 h8h7 d2d3)
root=$(build/paths fen "$fen" "${pre[@]}")
export BLACK_DEPTH=100
unset REPACK POOL TARGET_COLOR
for move in g8h6 h7h3 c6b4;do
  name=build/compare9-$move
  pos=$(build/paths fen "$root" "${line[@]}" "$move")
  if [[ ! -s $name.csv ]];then
    taskset -c 4 build/graft-repair 440000000 22 6 0 "$name.json" <<<"$pos" >"$name.tmp" 2>"$name.edges"
    if grep -Eq '^(win|loss),' "$name.tmp";then
      build/replay "$pos" "$name.json" >"$name.replay"
      diff <(cut -d, -f1-2 "$name.tmp") "$name.replay"
    fi
    mv "$name.tmp" "$name.csv"
  fi
  cat "$name.csv"
  if grep -q '^loss,' "$name.csv";then
    awk '$7=="g1h3" && $17!="d2d3"{printf "%s",$1;for(i=8;i<=NF;++i) printf " %s",$i;print ""}' build/runs/combined-5.plan >"$name.rows"
    echo "$name.json ${line[*]} $move" >>"$name.rows"
    build/paths join "$root" <"$name.rows" >"$name-tree.json"
    build/replay "$root" "$name-tree.json" |tee "$name-tree.replay"
  fi
done
