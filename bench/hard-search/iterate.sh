#!/usr/bin/env bash
# Continue a finite series of selective splits. Start after prefix.sh and
# survey.sh. Every line is a fixed Black choice leading to White to move.
# White wins found during probing invalidate their parent choice.
set -euo pipefail
study=bench/hard-search
export BLACK_DEPTH=${BLACK_DEPTH:-100}
export CORES=${CORES:-'5 6 8 9 15 16 17 18 19'}
first=$1
last=$2
slots=$3
shift 3
indices=("$@")
for ((wave=first;wave<=last;++wave));do
  archive="build/runs/wave-$wave"
  mkdir -p "$archive"
  lists=("$study"/{h4,deeper,drill,guided,next,alternatives}.lines)
  for ((prev=1;prev<wave;++prev));do
    if [[ -s build/runs/wave-$prev/moves.lines ]];then lists+=("build/runs/wave-$prev/moves.lines");fi
  done
  for i in "${indices[@]}"; do
    "$study/assemble.sh" "$i" "${lists[@]}"
    cp "build/runs/combined-$i.todo" "$archive/$i.todo"
    cp "build/runs/combined-$i.plan" "$archive/$i.plan"
  done
  if [[ ! -s $archive/moves.lines ]]; then
    cat "$archive"/*.todo | "$study/extend.sh" >"$archive/moves.tmp"
    mv "$archive/moves.tmp" "$archive/moves.lines"
  fi
  if [[ ! -s "$archive/moves.lines" ]]; then break; fi
  echo "Wave $wave, $(wc -l <"$archive/moves.lines") branches"
  "$study/survey.sh" "$slots" 20 6 0 "$archive/moves.lines" >"$archive/log"
done
