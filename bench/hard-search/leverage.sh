#!/usr/bin/env bash
# From independently replayed depth-three bridge proofs, re-search
# repeated attacking positions and pool any successful alternatives.
set -euo pipefail
s=bench/hard-search
round=${1:-1}
case $round in
  1) d=build/leverage; a=reuse18; b=reuse100;;
  2) d=build/leverage2; a=reuseWide; b=reuse28;;
  *) exit 1;;
esac
basis(){
  if ((round==1));then echo "build/bridge/$1-3.json";else echo "build/leverage/$1.json";fi
}
mkdir -p "$d"
unset RESET_LAYER SOLVER PLAIN FROM LIST DISCOUNT
export CORES=${CORES:-'0 1 2 3'}
c++ -O3 -std=c++23 -mcpu=native "$s/leverage.cpp" -o build/contest/leverage
fen(){
  build/paths fen "$(sed -n 5p tests/harder.fen)" c7c5 b4c5 a7a5 c5c6 b8c6 "$1"
}
export LINES=$d/targets
: >"$LINES"
for m in g1h3 g2g4 g2g3;do
  file=$(basis "$m")
  if [[ ! -s $d/$m.rank ]];then
    build/contest/leverage 384 "$(fen "$m")" "$file" >"$d/$m.work"
    mv "$d/$m.work" "$d/$m.rank"
  fi
  awk -v m="$m" '{$1=5;$2="c7c5 b4c5 a7a5 c5c6 b8c6";$3=m;print}' "$d/$m.rank" >>"$LINES"
done
if ((round==1));then
  DIRECT=1 QUIET_LIMIT=18 "$s/splitdag.sh" "$a" 6000000 18 7 3
  DIRECT=1 PLAIN=1 "$s/splitdag.sh" "$b" 6000000 18 6 0
else
  SOLVER=build/contest/wide DIRECT=1 QUIET_LIMIT=17 "$s/splitdag.sh" "$a" 10000000 19 9 3
  DIRECT=1 QUIET_LIMIT=28 "$s/splitdag.sh" "$b" 10000000 19 6 2
fi
{
  echo "wave,$(head -1 build/split-$a/results.csv)"
  for wave in "$a" "$b";do
    awk -v wave="$wave" 'NR>1{print wave "," $0}' "build/split-$wave/results.csv"
  done
} >"$d/trials.csv"
for m in g1h3 g2g4 g2g3;do
  # Import every verified result. Larger local strategies can still
  # offer useful shortcuts elsewhere in the globally induced graph.
  for wave in "$a" "$b";do
    awk -F, -v m="$m" -v wave="$wave" 'NR>1 && $4=="win" {
      n=split($3,p," ")
      if(p[6]!=m)next
      printf "build/split-%s/%s.json",wave,$1
      for(i=7;i<=n;i++)printf " %s",p[i]
      print ""
    }' "build/split-$wave/results.csv"
  done >"$d/$m.plan"
  root=$(fen "$m")
  /usr/bin/time -f '%M,%e' -o "$d/$m.time" build/contest/leverage apply "$root" "$(basis "$m")" <"$d/$m.plan" >"$d/$m.json" 2>"$d/$m.summary"
  build/replay "$root" "$d/$m.json" |tee "$d/$m.replay"
  cut -d, -f3 "$d/$m.summary" |diff - <(cut -d, -f2 "$d/$m.replay")
done
