#!/usr/bin/env bash
# Reproduce a cold or pooled search on a single promotion.
set -euo pipefail
export LC_ALL=C
s=proving-c4/rc1/promotions
d=${OUT:-build/c4-promotions}
mode=$1
id=$2
[[ $id =~ ^([1-9]|[12][0-9]|30)$ ]]
if [[ ${REBUILD:-1} == 1 ]];then
  BUILD_ONLY=1 OUT=$d bash proving-c4/rc1/index.sh
fi
unset POOL
case $mode in
  n10prom)
    export POOL=$d/pool
    if [[ ${REBUILD:-1} == 1 || ! -s $POOL ]];then
      tar -xzf "$s/pool.tar.gz" -C "$d"
      sed "s@^@$d/@" "$s/pool.list" | "$d/fuse" 'r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20' 23 "$POOL"
    fi ;;
  racefull) ;;
  *) exit 2 ;;
esac
export TARGET_COLOR=black RESET_LAYER=1 DISCOUNT=3 REPACK=1 DAG_ONLY=1
export CLOSED_BITS=20 MOVE_ORDER=27 BLACK_DEPTH=24 DAG_OUT=$d/$mode-$id.dag
fen=$(sed -n "${id}p" "$s/starts.tsv"|cut -f2)
rm -f "$DAG_OUT"
"$d/discount" 126000000 21 6 2 "$d/out.json" <<<"$fen" >"$DAG_OUT.raw"
cut -d, -f3-7 "$DAG_OUT.raw"
if [[ -s $DAG_OUT ]];then "$d/check" "$fen" "$DAG_OUT";else echo unknown;fi
