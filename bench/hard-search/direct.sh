#!/usr/bin/env bash
# Search a supplied branch from either side to move, with Black as target.
set -euo pipefail
export BLACK_DEPTH=110
unset POOL REPACK TARGET_COLOR
study=bench/hard-search
while read -r index path; do
  read -r -a moves <<<"$path"
  fen=$(build/paths fen "$(sed -n "${index}p" tests/harder.fen)" "${moves[@]}")
  name=build/direct-${path// /-}
  if [[ ! -s $name.csv ]];then
    taskset -c 5 build/graft-repair 420000000 22 6 0 "$name.json" <<<"$fen" >"$name.tmp" 2>"$name.edges"
    if grep -Eq '^(win|loss),' "$name.tmp";then
      build/replay "$fen" "$name.json" >"$name.replay"
      diff <(cut -d, -f1-2 "$name.tmp") "$name.replay"
    fi
    mv "$name.tmp" "$name.csv"
  fi
  echo "$path,$(cat "$name.csv")"
done <"$study/g4.lines"
