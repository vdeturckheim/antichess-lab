#!/usr/bin/env bash
# Reproduce the per-position equal-arc comparison. One directory per run.
set -euo pipefail
export LC_ALL=C
src="$PWD/bench/displacement"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
bash "$src/build.sh" "$d"
sed 's/graft::tag/graft::whiteTag/;s/bool(n.pos.side)/!bool(n.pos.side)/;s/bool(q.side)/!bool(q.side)/;s/bool(p.side)/!bool(p.side)/' bench/hard-search/fuse.cpp >"$d/freeze.cpp"
c++ -std=c++23 -O3 -I"$d" -Ibench/hard-search "$d/freeze.cpp" -o "$d/pack"
cd "$d"
zstdcat "$src/positions.tar.zst" | tar -xf -
export TARGET_COLOR=white RESET_LAYER=1 REPACK=1 DAG_ONLY=1 CLOSED_BITS=19
export MOVE_ORDER=$((71+37*89)) DISCOUNT=$((1+89%3)) BLACK_DEPTH=$((23+89%15))
trial() {
  set -eu
  local id=$1
  shift
  local stem="$arm/$id"
  export DAG_OUT="$PWD/$stem.dag"
  ./solve 43000000 21 6 2 "$stem.json" <<<"$*" >"$stem.csv" 2>"$stem.log"
  if [[ -f $DAG_OUT ]] && ./check "$*" "$DAG_OUT" >"$stem.stats"; then
    grep -q '^win,' "$stem.stats"
    echo "$arm $id $(cat "$stem.stats")"
  fi
}
export -f trial
unset POOL
for arm in hunt freeze control lifted;do
  mkdir -p "$arm"
  export arm
  if [[ $arm == freeze ]]; then
    export POOL="$PWD/$arm/index"
    ./pack '7r/4kpbp/P3p3/2P5/8/R7/4PPPP/3K1BNR b - - 1 16' 23 "$POOL" <freeze/paths
  elif [[ $arm != hunt ]]; then
    mode=0
    if [[ $arm == lifted ]];then mode=2;fi
    export POOL="$PWD/$arm/index"
    WRITE_POOL="$POOL" ./test "$mode" displace/in displace/queries "$arm/direct" >"$arm/matches"
    diff -u "$src/mode$mode.txt" "$arm/matches"
  fi
  if [[ -n ${ONLY_ID:-} ]];then
    awk -v id="$ONLY_ID" '$1==id' freeze/test >selected
    test -s selected
  else
    cp freeze/test selected
  fi
  xargs -n7 -P"${JOBS:-4}" bash -c 'trial "$@"' _ <selected >"$arm/accepted"
  sort "$arm/accepted"
done
