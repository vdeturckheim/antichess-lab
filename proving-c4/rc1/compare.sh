#!/usr/bin/env bash
# Run from repository root. WORKERS=1 is the conservative default.
set -euo pipefail
export LC_ALL=C
export s=proving-c4/rc1
export d=${OUT:-build/rc1}
export root='r1b5/8/np2p3/8/4P3/8/6PP/2N5 b - - 0 20'
bash "$s/build.sh"
for pair in check-dag fuse;do
  "${CXX:-c++}" -O3 -std=c++23 "bench/hard-search/$pair.cpp" -o "$d/$pair"
done
tar -xzf "$s/seed.tar.gz" -C "$d"
sed "s@^@$d/@" "$s/seed.list" | "$d/fuse" "$root" 23 "$d/index"
export TARGET_COLOR=black BLACK_DEPTH=21 RESET_LAYER=1 MOVE_ORDER=27 CLOSED_BITS=20 DAG_ONLY=1 REPACK=1
unset POOL
# Rotate conditions across boards. The last pair is a selective variant.
for j in {0..5};do for i in {1..16};do echo "$i" "$(((i+j)%6))";done;done |
xargs -n2 -P "${WORKERS:-1}" bash -ec '
  export WIDTH=0 DISCOUNT=1
  if (( $2 >= 2 ));then DISCOUNT=3;fi
  if (( $2 >= 4 ));then WIDTH=6;fi
  if (( $2 % 2 ));then export POOL="$d/index";fi
  fen=$(sed -n "${1}p" "$s/positions.tsv" | cut -f2)
  f=$d/trial-$1-$2
  rm -f "$f.dag"
  begin=$(date +%s%N)
  DAG_OUT="$f.dag" /usr/bin/time -f %M -o "$f.rss" "$d/select" 65000000 21 6 2 "$f.json" <<<"$fen" >"$f.csv" 2>"$f.log"
  proof=unknown,0,0,0,0,0
  if [[ -s $f.dag ]];then proof=$("$d/check-dag" "$fen" "$f.dag");fi
  end=$(date +%s%N)
  hits=$(sed -n "s/^#imports //p" "$f.log")
  echo "$1,$DISCOUNT,$WIDTH,$(($2%2)),$(cut -d, -f3,4 "$f.csv"),$hits,$((end-begin)),$(cat "$f.rss"),$proof" >"$f.row"
' _
{
 echo 'id,divisor,width,pool,expanded,arcs,hits,elapsed_ns,rss_kib,outcome,tree,states,choices,plies,quiet'
 for i in {1..16};do cat "$d"/trial-"$i"-{0..5}.row;done
} >"$d/results.csv"
