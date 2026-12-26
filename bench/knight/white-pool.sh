#!/usr/bin/env bash
# Freeze verified strategies from earlier waves as exact, immutable leaves.
set -euo pipefail
export LC_ALL=C
d=build/knight
s=bench/hard-search
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
[[ -f "$d/strategy.hpp" ]] || bench/knight/white-dag.sh
sed 's/graft::tag/graft::whiteTag/;s/bool(n.pos.side)/!bool(n.pos.side)/;s/bool(q.side)/!bool(q.side)/;s/bool(p.side)/!bool(p.side)/' "$s/fuse.cpp" >"$d/pack-white.cpp"
c++ -O3 -std=c++23 "${ARCH_FLAGS:--mcpu=native}" -I"$s" "$d/pack-white.cpp" -o "$d/pack-white"
if [[ ${WHITE_BUILD_ONLY:-0} == 1 ]];then exit 0;fi
{
  cat "$d"/kGraph*/*.row
  for w in A B C D E Alt AltB Harvest H{1..16};do
    if compgen -G "$d/bGraph$w/*.row" >/dev/null;then cat "$d/bGraph$w"/*.row;fi
  done
} |awk '$1~/\.dag$/'|sort -u >"$d/pool.white.list"
"$d/pack-white" "$start" 23 "$d/pool.white" <"$d/pool.white.list"
