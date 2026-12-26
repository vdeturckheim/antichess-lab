#!/usr/bin/env bash
# Group identical full FENs. An alias is only a proposed plan. The entire
# parent has to pass replay with the original clock and history.
set -euo pipefail
d=build/knight
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
map="$d/$1.alias"
: >"$map"
while read -r path;do
  if [[ $path ]];then printf '%s\t%s\n' "$(build/paths fen "$start" $path)" "$path";fi
done |awk -F'\t' -v map="$map" '!($1 in seen){seen[$1]=$2;print $2;next}
seen[$1]!=$2{print seen[$1]"\t"$2 >>map}'
