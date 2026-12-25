#!/usr/bin/env bash
set -euo pipefail
ulimit -c 0
dir=build/pressure-study
mkdir -p "$dir"
c++ -O3 -std=c++20 tests/replies.cpp -o "$dir/replies"
"$dir/replies" 78413 4 |awk -F '\t' 'NR%5==2{print $2}' >"$dir/fresh.fen"
head -6 tests/ladder.fen >"$dir/ladder.fen"
export OMP_PROC_BIND=true OMP_PLACES=cores
echo 'dataset,backend,width,trial,position,outcome,expanded,stored,verified,search_us,total_us,hits' >"$dir/results.csv"
run(){
 local setname=$1 cap=$2 trials=$3
 shift 3
 local n=$(wc -l <"$dir/$setname.fen")
 { head -1 tests/ladder.fen
   for ((j=0;j<trials;j++));do cat "$dir/$setname.fen";done; } >"$dir/input"
 for cfg in "$@"; do
  echo "$setname $cfg"
  taskset -c 5-9,15-19 build/antichess "${cfg%/*}" prove "$cap" "${cfg#*/}" <"$dir/input" >"$dir/proofs" 2>"$dir/stats"
  cut -d '"' -f4 "$dir/proofs" >"$dir/outcomes"
  paste "$dir/outcomes" "$dir/stats" | awk -v n="$n" -v r="$trials" -v setname="$setname" -v mode="${cfg%/*}" -v width="${cfg#*/}" '
   BEGIN{OFS=","}
   NF!=7 || ($1=="unknown")!=($4=="verified=0"){exit 1}
   NR>1{for(i=2;i<=7;i++)sub(/^[^=]+=/,"",$i); print setname,mode,width,1+int((NR-2)/n),1+(NR-2)%n,$0}
   END{if(NR!=n*r+1)exit 1}' >>"$dir/results.csv"
 done
}
run ladder 20000000 5 dfpn/1 dfpn/6 pressure/1 pressure/2 pressure/4 pressure/6 pressure/8 pressure/10 negamax/4096 material/4096
run fresh 2000000 3 dfpn/1 pressure/1 pressure/4 pressure/8 negamax/4096 material/4096
# Equal allowance per worker, higher total memory than the fresh set.
cp "$dir/fresh.fen" "$dir/perworker.fen"
run perworker 8000000 3 pressure/4
run perworker 16000000 3 pressure/8
# Recheck the single-worker baseline at the largest aggregate allowance.
cp "$dir/fresh.fen" "$dir/large.fen"
run large 16000000 3 dfpn/1
run fresh 2000000 3 bands/4096
for n in 15 23; do
  fen=$(sed -n "${n}p" "$dir/fresh.fen")
  echo "$fen" |taskset -c 5-9,15-19 build/antichess pressure prove 16000000 8 >"$dir/proof$n.json"
  build/replay "$fen" "$dir/proof$n.json"
done
