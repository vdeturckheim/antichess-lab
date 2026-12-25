#!/usr/bin/env bash
# Continued search after 1.h3 Nh6 on one Linux Arm machine.
set -euo pipefail
s=bench/hard-search
export CORES=${CORES:-'0 1 2 3'}
unset FROM LIST DIRECT LINES FOCUS_INPUTS WHITE_PROBE RESET_LAYER QUIET_LIMIT POOL
mkdir -p build/contest
if [[ ${AUDIT:-0} != 1 ]];then
c++ -std=c++23 -O3 tests/replay.cpp -o build/replay
c++ -std=c++23 -O3 -mcpu=native bench/frontier/dag.cpp -o build/contest/dag
c++ -std=c++23 -O3 -mcpu=native "$s/fuse.cpp" -o build/contest/fuse
c++ -std=c++23 -O3 -mcpu=native "$s/paths.cpp" -o build/paths
c++ -std=c++23 -O3 -mcpu=native "$s/check-dag.cpp" -o build/check-dag
c++ -std=c++23 -O3 -mcpu=native "$s/join-dag.cpp" -o build/join-dag
c++ -std=c++23 -O3 -mcpu=native -DHARD_SEED -DHARD_CLOSED -DHARD_FREEZE "$s/discount.cpp" -o build/contest/frozen
build/contest/frozen --test
fi
export CERT_DAG=1 DAG_ONLY=1 REPACK=1 PLAIN=1 CLOSED_BITS=21 MOVE_ORDER=9 DISCOUNT=1 SOLVER=build/contest/frozen
echo '6 g8h6' >build/ash1.lines
FOCUS_INPUTS=build "$s/splitdag.sh" ash1 143000000 21 6 0
awk -F, '$1==6&&$7~/^g8h6 (g2g3|g2g4|c2c3|f2f3 e7e6)/&&NF==18&&split($7,a," ")>2{print "6 "$7}' "$s/trials.csv" |LC_ALL=C sort -u >build/ash2.lines
DIRECT=1 LINES=build/ash2.lines CLOSED_BITS=18 "$s/splitdag.sh" ash2 26500000 19 6 0
awk -F, '$1==6&&$7~/^g8h6 g2g[34]/&&$8=="unknown" {print "6 "$7}' "$s/trials.csv" |LC_ALL=C sort -u >build/ash3.lines
DIRECT=1 LINES=build/ash3.lines MOVE_ORDER=0 DISCOUNT=2 "$s/splitdag.sh" ash3 282000000 22 6 0
awk -F, '$1==6&&$7~/^g8h6 c2c3 b8a6 /&&$8=="unknown" {print "6 "$7}' "$s/trials.csv" |LC_ALL=C sort -u >build/ash4.lines
DIRECT=1 LINES=build/ash4.lines MOVE_ORDER=0 DISCOUNT=2 "$s/splitdag.sh" ash4 212000000 22 6 0
for second in g2g3 g2g4 c2c3;do
  prefix="g8h6 $second h6g4 h3g4"
  build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read -r m;do
    echo "6 $prefix $m"
  done
done >build/ash5.lines
FOCUS_INPUTS=build MOVE_ORDER=0 DISCOUNT=2 "$s/splitdag.sh" ash5 97000000 21 6 0
for i in 312 338;do
  read -r row prefix < <(sed -n "${i}p" build/ash2.lines)
  build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read -r m;do echo "6 $prefix $m";done
done >build/ash6.lines
FOCUS_INPUTS=build MOVE_ORDER=0 DISCOUNT=1 PLAIN=0 QUIET_LIMIT=20 CLOSED_BITS=18 "$s/splitdag.sh" ash6 18500000 19 8 2
# This snapshot was selected while other trials were still running.
cat >build/ash7.lines <<'LINES'
6 g8h6 f2f3 e7e6 b2b3 f8a3 b1a3 h6g4 f3g4 h8f8 a3b1 d8g5 e2e3
6 g8h6 f2f3 e7e6 b2b4 f8b4 h1h2
6 g8h6 f2f3 e7e6 b2b4 f8b4 c2c3 b4c3 b1c3 b7b5 c3b5 d8f6 b5c7
6 g8h6 f2f3 e7e6 b2b4 f8b4 d2d3 b4e1 c1h6 g7h6 d1e1 d8h4 e1h4
6 g8h6 f2f3 e7e6 b2b4 f8b4 g2g4 b4d2 b1d2 h6g4 f3g4 b8c6 g1f3
6 g8h6 f2f3 e7e6 b2b4 f8b4 g2g4 b4d2 b1d2 h6g4 f3g4 b8c6 c2c3
6 g8h6 f2f3 e7e6 b2b4 f8b4 h3h4 b4d2 d1d2 d8h4 d2h6 g7h6 c1h6
6 g8h6 f2f3 e7e6 c2c3 f8b4 c3b4 c7c5 b4c5 d8f6 d1c2 f6f3 c2h7
6 g8h6 f2f3 e7e6 c2c3 f8b4 c3b4 c7c5 b4c5 d8f6 d1c2 f6f3 g2f3
6 g8h6 f2f3 e7e6 c2c4 b7b5 c4b5
LINES
DIRECT=1 LINES=build/ash7.lines MOVE_ORDER=0 DISCOUNT=2 "$s/splitdag.sh" ash7 113000000 21 6 0
cat >build/ash8.lines <<'LINES'
6 g8h6 g2g3 h6g4 h3g4 g7g5 h1h7 h8h7
6 g8h6 g2g4 h6g4 h3g4 f7f5 g4f5 g7g6 f5g6 h7g6 h1h8 e8f7
LINES
FOCUS_INPUTS=build MOVE_ORDER=9 "$s/splitdag.sh" ash8 98000000 21 6 0
for move in f7f8 d8f8;do echo "6 g8h6 g2g4 h6g4 h3g4 f7f5 g4f5 g7g6 f5g6 h7g6 h1h8 e8f7 h8f8 $move";done >build/ash9.lines
FOCUS_INPUTS=build MOVE_ORDER=0 DISCOUNT=2 "$s/splitdag.sh" ash9 118000000 21 6 0
cat >build/ash10.lines <<'LINES'
6 g8h6 g2g3 h6g4 h3g4 g7g5 h1h7 h8h7 c2c3 b8a6
6 g8h6 g2g3 h6g4 h3g4 g7g5 h1h7 h8h7 g1h3 h7h3
LINES
FOCUS_INPUTS=build MOVE_ORDER=0 DISCOUNT=2 "$s/splitdag.sh" ash10 116000000 21 6 0
echo '6 g8h6 g2g3 h6g4 h3g4 g7g5 h1h7 h8h7 g1h3 h7h3 f1h3 e7e6' >build/ash11.lines
FOCUS_INPUTS=build MOVE_ORDER=9 "$s/splitdag.sh" ash11 83100000 21 6 0
tail -1 build/ash9.lines >build/ash12.lines
FOCUS_INPUTS=build MOVE_ORDER=9 "$s/splitdag.sh" ash12 141000000 22 6 0
cat >build/ash13.lines <<'LINES'
6 g8h6 c2c3 b8a6 d1a4 a6b4
6 g8h6 c2c3 b8a6 f2f3 h6g4
6 g8h6 g2g3 h6g4 h3g4 g7g5 h1h7 h8h7 c2c3 b8a6 d1a4 a6b4
LINES
FOCUS_INPUTS=build MOVE_ORDER=0 DISCOUNT=2 "$s/splitdag.sh" ash13 158000000 22 6 0
if [[ ${AUDIT:-0} != 1 ]];then
cat build/split-ash{1,2,6}/*.row |LC_ALL=C sort -u >build/ash-pool.plan
build/contest/fuse "$(sed -n 6p tests/harder.fen)" 21 build/ash-pool.bin <build/ash-pool.plan 2>build/ash-pool.log
fi
awk -F, '$4=="unknown" {k=$3;sub(/ [^ ]+$/,"",k);c[k]++;key[++n]=k;v[n]=$3}END{for(i=1;i<=n;i++)if(c[key[i]]<=2)print "6 "v[i]}' build/split-ash6/results.csv >build/ash14.lines
DIRECT=1 LINES=build/ash14.lines POOL=build/ash-pool.bin "$s/splitdag.sh" ash14 132000000 22 6 0
cat >build/ash15.lines <<'LINES'
6 g8h6 g2g3 h6g4 h3g4 g7g5 h1h7 h8h7 c2c3 b8a6 g1h3 h7h3
6 g8h6 g2g3 h6g4 h3g4 g7g5 h1h7 h8h7 g1h3 h7h3 f1h3 e7e6 b2b4 f8b4
6 g8h6 g2g3 h6g4 h3g4 g7g5 h1h7 h8h7 g1h3 h7h3 f1h3 e7e6 h3f1 d8f6
6 g8h6 g2g4 h6g4 h3g4 f7f5 g4f5 g7g6 f5g6 h7g6 h1h8 e8f7 h8f8 d8f8 e2e3 b7b5
LINES
FOCUS_INPUTS=build POOL=build/ash-pool.bin MOVE_ORDER=0 DISCOUNT=2 "$s/splitdag.sh" ash15 45700000 20 6 0
read -r row rest < <(tail -1 build/ash15.lines)
build/paths moves "$(sed -n 6p tests/harder.fen)" $rest f1b5 |while read -r m;do echo "6 $rest f1b5 $m";done >build/ash16.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash16 14300000 19 8 2
FROM=ash16 WHITE_PROBE=1 CERT_DAG=0 SOLVER=build/contest/dag PLAIN=0 QUIET_LIMIT=18 "$s/splitdag.sh" ash17 8300000 19 8 2
awk -F, 'NR==FNR{if($4=="loss")b[$3]=1;next} FNR>1{p=$3;sub(/ [a-h][1-8][a-h][1-8][nrqbk]?$/,"",p);if(b[$3])bad[p]++;if($4=="unknown"){t[p]++;k[++n]=p;v[n]="6 "$3}}END{for(i=1;i<=n;i++)if(!bad[k[i]]&&t[k[i]]<=4)print v[i]}' build/split-ash17/results.csv build/split-ash16/results.csv >build/ash18.lines
DIRECT=1 LINES=build/ash18.lines MOVE_ORDER=9 DISCOUNT=1 "$s/splitdag.sh" ash18 108000000 22 6 0
while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done <build/ash18.lines >build/ash19.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash19 12000000 18 8 2
awk '$19=="g6g5"&&$21=="b8d7"&&($22=="g1e2"||$22=="e1e2"){$1="";sub(/^ /,"");print}' build/split-ash19/inputs >build/ash20.lines
DIRECT=1 LINES=build/ash20.lines POOL=build/ash-pool.bin MOVE_ORDER=9 DISCOUNT=1 "$s/splitdag.sh" ash20 220000000 22 6 0
while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done <build/ash20.lines >build/ash21.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash21 8300000 18 8 2
cat >build/ash22.lines <<'LINES'
6 g8h6 c2c3 b8a6 d1a4 a6b4 a4b4 b7b6
6 g8h6 c2c3 b8a6 f2f3 h6g4 f3g4 g7g5
LINES
FOCUS_INPUTS=build MOVE_ORDER=0 DISCOUNT=2 POOL=build/ash-pool.bin "$s/splitdag.sh" ash22 96000000 21 6 0
echo '6 g8h6 c2c3 b8a6 d1a4 a6b4 a4b4 b7b6 b4b6 c7b6' >build/ash23.lines
FOCUS_INPUTS=build MOVE_ORDER=9 DISCOUNT=1 POOL=build/ash-pool.bin "$s/splitdag.sh" ash23 139000000 21 6 0
tail -1 build/ash20.lines >build/ash24.lines
DIRECT=1 LINES=build/ash24.lines MOVE_ORDER=0 DISCOUNT=2 "$s/splitdag.sh" ash24 322000000 23 6 0
DIRECT=1 LINES=build/ash24.lines MOVE_ORDER=117 DISCOUNT=2 POOL=build/ash-pool.bin "$s/splitdag.sh" ash25 322000000 23 6 0
awk 'NR==2||NR==13{m=(NR==2?"a8b8":"e7e6");$1="";sub(/^ /,"");print $0,m}' build/split-ash23/inputs >build/ash26.lines
FOCUS_INPUTS=build MOVE_ORDER=0 DISCOUNT=2 POOL=build/ash-pool.bin "$s/splitdag.sh" ash26 95000000 21 6 0
awk 'NR==36{$1="";sub(/^ /,"");print $0,"d8h4"}' build/split-ash26/inputs >build/ash27.lines
FOCUS_INPUTS=build MOVE_ORDER=9 POOL=build/ash-pool.bin "$s/splitdag.sh" ash27 202000000 22 6 0
while read id row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done <build/split-ash27/inputs >build/ash28.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash28 9980000 18 8 2
awk 'NR==915{$1="";sub(/^ /,"");print}' build/split-ash21/inputs >build/ash29.lines
DIRECT=1 LINES=build/ash29.lines MOVE_ORDER=9 POOL=build/ash-pool.bin "$s/splitdag.sh" ash29 235000000 22 6 0
awk 'NR==17||NR==18||NR==25||NR==28{$1="";sub(/^ /,"");print}' build/split-ash28/inputs >build/ash30.lines
DIRECT=1 LINES=build/ash30.lines POOL=build/ash-pool.bin MOVE_ORDER=9 "$s/splitdag.sh" ash30 128000000 21 6 0
while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done <build/ash29.lines >build/ash31.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash31 9800000 18 8 2
awk 'NR==29{$1="";sub(/^ /,"");print}' build/split-ash28/inputs >build/ash32.lines
DIRECT=1 LINES=build/ash32.lines POOL=build/ash-pool.bin MOVE_ORDER=9 "$s/splitdag.sh" ash32 198000000 22 6 0
{ cat build/ash32.lines;awk 'NR==2{$1="";sub(/^ /,"");print}' build/split-ash31/inputs; } |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash33.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash33 13800000 18 8 2
{ awk 'NR==5{$1="";sub(/^ /,"");print}' build/split-ash33/inputs;awk 'NR==2{$1="";sub(/^ /,"");print}' build/split-ash31/inputs; } >build/ash34.lines
DIRECT=1 LINES=build/ash34.lines POOL=build/ash-pool.bin MOVE_ORDER=9 "$s/splitdag.sh" ash34 243000000 22 6 0
head -1 build/ash34.lines|while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash35.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash35 14400000 18 8 2
awk 'NR==163||NR==315{$1="";sub(/^ /,"");print}' build/split-ash33/inputs >build/ash36.lines
DIRECT=1 LINES=build/ash36.lines POOL=build/ash-pool.bin MOVE_ORDER=9 "$s/splitdag.sh" ash36 148000000 21 6 0
awk 'NR==143||NR==199||NR==218||NR==404||NR==449{$1="";sub(/^ /,"");print}' build/split-ash33/inputs >build/ash37.lines
DIRECT=1 LINES=build/ash37.lines MOVE_ORDER=0 DISCOUNT=2 "$s/splitdag.sh" ash37 106000000 21 6 0
awk 'NR<=3{$1="";sub(/^ /,"");print}' build/split-ash33/inputs >build/ash38.lines
DIRECT=1 LINES=build/ash38.lines POOL=build/ash-pool.bin MOVE_ORDER=9 "$s/splitdag.sh" ash38 126000000 21 6 0
while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done <build/ash38.lines >build/ash39.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash39 14300000 19 8 2
awk 'NR==2||NR==3||NR==4||NR==8||NR==9||NR==13||NR==14{$1="";sub(/^ /,"");print}' build/split-ash39/inputs >build/ash40.lines
DIRECT=1 LINES=build/ash40.lines MOVE_ORDER=9 POOL=build/ash-pool.bin "$s/splitdag.sh" ash40 149000000 22 6 0
awk 'NR==34||NR==35{$1="";sub(/^ /,"");print}' build/split-ash39/inputs >build/ash41.lines
DIRECT=1 LINES=build/ash41.lines MOVE_ORDER=9 POOL=build/ash-pool.bin "$s/splitdag.sh" ash41 153000000 22 6 0
while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done <build/ash41.lines >build/ash42.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash42 9120000 18 8 2
awk 'NR==8{$1="";sub(/^ /,"");print}' build/split-ash42/inputs >build/ash43.lines
DIRECT=1 LINES=build/ash43.lines MOVE_ORDER=9 POOL=build/ash-pool.bin "$s/splitdag.sh" ash43 166000000 22 6 0
if [[ ${AUDIT:-0} == 1 ]];then exit 0;fi
"$s/beasley-join.sh"
{
  printf 'wave,'
  head -1 build/split-ash1/results.csv
  for i in $(seq 1 43);do
    d=build/split-ash$i
    awk -F, -v name=ash$i 'NR>1{print name","$0}' "$d/results.csv"
  done
} |gzip -nc9 >build/beasley/trials.csv.gz
