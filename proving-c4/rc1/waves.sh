#!/usr/bin/env bash
# Re-run one recorded job, e.g. bash proving-c4/rc1/waves.sh rcretry 2
set -euo pipefail
export LC_ALL=C
s=proving-c4/rc1
d=${OUT:-build/rc1-waves}
mkdir -p "$d"
wave=$1
id=$2
[[ $id =~ ^[1-9][0-9]*$ ]]
fen=$(awk -F, -v w="$wave" -v i="$id" '$1==w&&$2==i{print $4}' "$s/waves.csv")
test -n "$fen"
if [[ ${REBUILD:-1} == 1 ]];then
  OUT=$d bash "$s/build.sh"
  for file in check-dag fuse;do
    "${CXX:-c++}" -O3 -std=c++23 "bench/hard-search/$file.cpp" -o "$d/$file"
  done
fi
unset POOL
export TARGET_COLOR=black RESET_LAYER=1 DISCOUNT=1 REPACK=1 DAG_ONLY=1 WIDTH=0
export CLOSED_BITS=20 MOVE_ORDER=0 BLACK_DEPTH=24
bits=21 scale=5 slack=3
case "$wave" in
  rcholes) bits=23 CLOSED_BITS=22 cap=490000000 ;;
  rcleads) MOVE_ORDER=7 cap=91000000 scale=6 slack=1 BLACK_DEPTH=29 ;;
  rcdeep) cap=120000000 ;;
  rcretry)
    cap=156000000 DISCOUNT=3 MOVE_ORDER=27 scale=6 slack=2 BLACK_DEPTH=21
    export POOL="$d/wave-index"
    if [[ ${REBUILD:-1} == 1 || ! -s $POOL ]];then
      tar xzf "$s/seed.tar.gz" -C "$d"
      sed "s@^@$d/@" "$s/seed.list" | "$d/fuse" 'r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20' 23 "$POOL"
    fi ;;
  *) exit 2 ;;
esac
export DAG_OUT=$d/$wave-$id.dag
rm -f "$DAG_OUT"
"$d/select" "$cap" "$bits" "$scale" "$slack" "$d/unused.json" <<<"$fen" >"$DAG_OUT.stats"
cut -d, -f3-7 "$DAG_OUT.stats"
if [[ -s $DAG_OUT ]];then
  "$d/check-dag" "$fen" "$DAG_OUT"
else
  echo unknown
fi
