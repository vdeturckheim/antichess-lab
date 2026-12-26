#!/usr/bin/env bash
# Compose a checked White strategy for each specified qxCut2 parent.
set -euo pipefail
d=build/hunt
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
bench/qxd2/white.sh
for id in "$@";do
  prefix=$(sed -n "${id}p" "$d/qxCut2/list" |cut -d' ' -f2-)
  fen=$(build/paths fen "$start" $prefix)
  {
    if [[ $id == 48 ]];then
      cat "$d/qxBack"/{21..29}.row "$d/qxWall/4.row" "$d/qxBack"/{31..34}.row "$d/qxBack"/{36..41}.row
      cat "$d/qxFence"/{12..21}.row "$d/qxBrick/5.row" "$d/qxFence"/{23..24}.row "$d/qxBrick/6.row" "$d/qxFence"/{26..30}.row
    elif [[ $id == 40 ]];then
      cat "$d/qxBack/1.row" "$d/qxFinal"/{1..3}.row "$d/qxFence/2.row" "$d/qxWall/2.row" "$d/qxBack"/{4..16}.row "$d/qxWall/3.row" "$d/qxBack"/{18..20}.row
    else exit 1;fi
  } |awk -v p="$prefix " '{file=$1;sub(/^[^ ]+ /,"");if(index($0,p)!=1)exit 1;print file,substr($0,length(p)+1)}' |
    "$d/white" join "$fen" >"$d/$id.json"
  build/replay "$fen" "$d/$id.json"
done

if [[ -s "$d/40.json" && -s "$d/48.json" ]];then
  prefix=$(sed -n '95p' "$d/q5next/list" |cut -d' ' -f2-)
  fen=$(build/paths fen "$start" $prefix)
  {
    awk -v p="$prefix " '{file=$1;sub(/^[^ ]+ /,"");if(index($0,p)==1)print file,substr($0,length(p)+1)}' "$d/qxCut2"/*.row
    echo "$d/40.json e8e7"
    echo "$d/48.json g8e7"
  } |"$d/white" join "$fen" >"$d/nc6.json"
  build/replay "$fen" "$d/nc6.json"
fi
