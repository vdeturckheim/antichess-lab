#!/usr/bin/env bash
# Search the remaining 4.Ba3, 4.d3 and 4.g3 subtrees for 1.b4.
# All lists are fixed in the repository. These commands are serial
# across rounds. Some rounds originally ran concurrently on disjoint cores.
set -euo pipefail
s=bench/hard-search
split=$s/splitdag.sh
export CORES=${CORES:-'0 1 2 3 4 5 6 7'}
unset DIRECT LIST SOLVER RESET_LAYER PLAIN FROM DISCOUNT QUIET_LIMIT LINES KEYS WHITE_PROBE REPACK CERT_DAG POOL DAG_OUT DAG_ONLY MOVE_ORDER CLOSED_BITS
export FOCUS_INPUTS=build/focus-inputs
mkdir -p "$FOCUS_INPUTS"
awk -F '\t' -v d="$FOCUS_INPUTS" 'NR>1{
  if(NF!=2 || $1!~/^[a-z0-9]+$/)exit 1
  f=d"/"$1".lines"
  print $2 >f
}' "$s/focus-inputs.tsv"
c++ -O3 -std=c++23 -mcpu=native "$s/paths.cpp" -o build/paths
c++ -O3 -std=c++23 -mcpu=native "$s/discount.cpp" -o build/contest/discount
build/contest/discount --test
"$split" bishop 85000000 21 6 2
"$split" queen 130000000 22 6 2
"$split" knight 130000000 22 6 2
"$split" focus2 110000000 22 6 2
FROM=focus2 PLAIN=1 "$split" focus2p 210000000 23 6 0
"$split" focus3 100000000 22 6 2
FROM=focus3 PLAIN=1 "$split" focus3p 200000000 23 6 0
"$split" foursmall 110000000 22 6 2
"$split" fourwide 105000000 22 6 2
"$split" stage5g 160000000 22 6 2
"$split" stage6g 150000000 22 6 2
DIRECT=1 PLAIN=1 "$split" stageprobe 210000000 23 6 0
"$split" stageforced 110000000 22 6 2
"$split" stagewide 117000000 22 6 2
"$split" stage7g 117000000 22 6 2
"$split" stage8g 117000000 22 6 2
"$split" stage9g 138000000 22 6 2
"$split" stage10g 110000000 22 6 2
for mode in half quarter;do
  divisor=2
  if [[ $mode == quarter ]];then divisor=4;fi
  SOLVER=build/contest/discount DISCOUNT=$divisor LIST=stageprobe DIRECT=1 PLAIN=1 "$split" "stage$mode" 210000000 23 6 0
done
DIRECT=1 PLAIN=1 "$split" stage11p 155000000 22 6 0
"$split" stagebishop 110000000 22 6 2
"$split" stagequeen 145000000 22 6 2
"$split" stage11g 170000000 22 6 2
SOLVER=build/contest/discount DISCOUNT=4 PLAIN=1 DIRECT=1 "$split" stagedirect 125000000 22 6 0
"$split" stagebroad 130000000 22 6 2
"$split" stage12g 153000000 22 6 2
"$split" stage13g 155000000 22 6 2
"$split" stage14g 155000000 22 6 2
"$split" stage15g 155000000 22 6 2
"$split" stage16mix 146000000 22 6 2
"$split" stage17g 160000000 22 6 2
"$split" stage18mix 155000000 22 6 2
"$split" staged3 140000000 22 6 2
"$split" stageb2 150000000 22 6 2
SOLVER=build/contest/discount DISCOUNT=4 LIST=staged4 PLAIN=1 DIRECT=1 "$split" staged4k 133000000 22 6 0
"$split" stageb4 144000000 22 6 2
"$split" staged5 135000000 22 6 2
SOLVER=build/contest/discount DISCOUNT=1 LIST=stageprobe DIRECT=1 PLAIN=1 "$split" stageunit 210000000 23 6 0
SOLVER=build/contest/discount DISCOUNT=4 LIST=stageall1 PLAIN=1 DIRECT=1 "$split" stageall1k 121000000 22 6 0
c++ -O3 -std=c++23 -mcpu=native -DWIDE_DFPN bench/frontier/dag.cpp -o build/contest/wide
"$s/relay17.sh"
SOLVER=build/contest/wide QUIET_LIMIT=17 DIRECT=1 "$split" stagew1 180000000 21 9 3
QUIET_LIMIT=18 "$split" stage22 4500000 21 7 3
QUIET_LIMIT=18 "$split" stageq1 38000000 21 7 3
QUIET_LIMIT=18 "$split" stageq2 125000000 21 7 3
FROM=stageq1 PLAIN=1 "$split" stageq1p 125000000 22 6 0
QUIET_LIMIT=18 "$split" stageq3 90000000 21 7 3
QUIET_LIMIT=18 "$split" stageq4 140000000 21 7 3
SOLVER=build/contest/wide QUIET_LIMIT=18 DIRECT=1 "$split" stagew2 145000000 21 7 3
QUIET_LIMIT=18 "$split" stageq5 95000000 21 7 3
QUIET_LIMIT=18 "$split" stageq6 110000000 21 7 3
SOLVER=build/contest/wide QUIET_LIMIT=17 DIRECT=1 "$split" stagew3 175000000 21 9 3
QUIET_LIMIT=18 "$split" stageq7 125000000 21 7 3
QUIET_LIMIT=18 "$split" stageq8 155000000 21 7 3
SOLVER=build/contest/wide QUIET_LIMIT=17 DIRECT=1 "$split" stagew4 144000000 21 9 3
SOLVER=build/contest/wide QUIET_LIMIT=17 DIRECT=1 "$split" stagew5 149000000 21 9 3
QUIET_LIMIT=18 "$split" stageq9 106000000 21 7 3
QUIET_LIMIT=18 "$split" stageq10 140000000 21 7 3
FROM=stageq9 PLAIN=1 "$split" stageq9p 150000000 23 6 0
SOLVER=build/contest/wide QUIET_LIMIT=12 DIRECT=1 "$split" stagew6 103000000 21 7 3
QUIET_LIMIT=18 "$split" stageq11 76000000 21 7 3
SOLVER=build/contest/wide QUIET_LIMIT=12 DIRECT=1 "$split" stagew7 150000000 21 7 3
FROM=stageq11 PLAIN=1 "$split" stageq11p 133000000 23 6 0
QUIET_LIMIT=18 "$split" stageq12 50000000 21 7 3
QUIET_LIMIT=18 "$split" stageq13 145000000 21 7 3
QUIET_LIMIT=18 "$split" stageq14 118000000 21 7 3
QUIET_LIMIT=18 "$split" stagemini1 2250000 18 7 3
FROM=stageq13 PLAIN=1 "$split" stageq13p 133000000 23 6 0
FROM=stageq14 PLAIN=1 "$split" stageq14p 179000000 23 6 0
QUIET_LIMIT=18 "$split" stageq15 90000000 21 7 3
FROM=stageq15 PLAIN=1 "$split" stageq15p 142000000 23 6 0
SOLVER=build/contest/wide QUIET_LIMIT=15 DIRECT=1 "$split" stagew8 99000000 21 7 3
c++ -O3 -std=c++23 -mcpu=native "$s/attach.cpp" -o build/contest/attach
"$s/attach.sh" a 7 500000 c1a3 d2d3
QUIET_LIMIT=18 "$split" stageq16 135000000 21 7 3
QUIET_LIMIT=18 "$split" stageq17 122000000 21 7 3
"$s/attach.sh" b 10 3000000 c1a3
FROM=stageq16 PLAIN=1 "$split" stageq16p 145000000 23 6 0
QUIET_LIMIT=18 "$split" stagemini2 3450000 18 7 3
"$s/attach.sh" b 10 3000000 d2d3
QUIET_LIMIT=18 "$split" stageq18 118000000 21 7 3
SOLVER=build/contest/wide QUIET_LIMIT=18 DIRECT=1 "$split" stagew9 124000000 21 9 3
FROM=stageq18 PLAIN=1 "$split" stageq18p 99000000 23 6 0
QUIET_LIMIT=18 "$split" stageq19 135000000 21 7 3
SOLVER=build/contest/wide QUIET_LIMIT=17 DIRECT=1 "$split" stagew10 110000000 21 9 3
FROM=stageq19 PLAIN=1 "$split" stageq19p 155000000 23 6 0
WHITE_PROBE=1 DIRECT=1 LIST=stageb12 QUIET_LIMIT=17 "$split" ban1 80000000 21 7 3
WHITE_PROBE=1 FROM=stagemini1 QUIET_LIMIT=17 "$split" ban2 2400000 18 7 3
WHITE_PROBE=1 FROM=stagemini2 QUIET_LIMIT=17 "$split" ban3 2400000 18 7 3
WHITE_PROBE=1 FROM=stageq18 QUIET_LIMIT=17 "$split" ban4 8000000 19 7 3
SOLVER=build/contest/wide QUIET_LIMIT=17 DIRECT=1 "$split" stagew11 112000000 21 9 3
QUIET_LIMIT=18 "$split" stageq20 83000000 21 7 3
SOLVER=build/contest/wide QUIET_LIMIT=18 DIRECT=1 "$split" stagew12 142000000 21 7 3
QUIET_LIMIT=18 "$split" stagemini3 2200000 18 7 3
QUIET_LIMIT=18 "$split" stageq21 180000000 21 7 3
QUIET_LIMIT=18 "$split" stagemini4 1300000 18 7 3
QUIET_LIMIT=18 "$split" stageq22 145000000 21 7 3
WHITE_PROBE=1 FROM=stagemini3 QUIET_LIMIT=17 "$split" ban5 2400000 18 7 3
WHITE_PROBE=1 FROM=stagemini4 QUIET_LIMIT=17 "$split" ban6 1500000 18 7 3
QUIET_LIMIT=18 "$split" stageq23 4800000 21 7 3
QUIET_LIMIT=18 "$split" stageq23c 4800000 21 6 2
FROM=stageq21 PLAIN=1 "$split" stageq21p 180000000 23 6 0
QUIET_LIMIT=18 "$split" stageq24 125000000 21 7 3
SOLVER=build/contest/wide QUIET_LIMIT=18 DIRECT=1 "$split" stagew13 142000000 21 9 3
QUIET_LIMIT=18 "$split" stagemini5 4200000 18 7 3
FROM=stageq24 PLAIN=1 "$split" stageq24p 175000000 23 6 0
QUIET_LIMIT=18 "$split" stageq25 138000000 21 7 3
WHITE_PROBE=1 FROM=stagemini5 QUIET_LIMIT=18 "$split" ban7 3500000 18 7 3
SOLVER=build/contest/wide QUIET_LIMIT=22 DIRECT=1 "$split" stagew14 168000000 21 10 2
SOLVER=build/contest/wide QUIET_LIMIT=22 DIRECT=1 "$split" stagew15 109000000 21 10 2
QUIET_LIMIT=18 "$split" stagemini6 5300000 18 7 3
WHITE_PROBE=1 DIRECT=1 LIST=staged19 SOLVER=build/contest/wide QUIET_LIMIT=22 "$split" ban8 135000000 21 10 2
SOLVER=build/contest/wide QUIET_LIMIT=22 DIRECT=1 "$split" stagew16 266000000 21 10 2
WHITE_PROBE=1 DIRECT=1 LIST=staged15 SOLVER=build/contest/wide QUIET_LIMIT=18 "$split" ban9 82000000 21 7 3
WHITE_PROBE=1 FROM=stagemini6 QUIET_LIMIT=18 "$split" ban10 2900000 18 7 3
WHITE_PROBE=1 FROM=stageq25 QUIET_LIMIT=18 "$split" ban11 14500000 19 7 3
SOLVER=build/contest/wide QUIET_LIMIT=22 "$split" stageq26 100000000 21 10 2
SOLVER=build/contest/discount DISCOUNT=4 LIST=staged20 PLAIN=1 DIRECT=1 "$split" staged20k 132000000 22 6 0
QUIET_LIMIT=18 "$split" stagemini7 7000000 18 7 3
FROM=stageq26 PLAIN=1 "$split" stageq26p 185000000 23 6 0
WHITE_PROBE=1 FROM=stagemini7 QUIET_LIMIT=18 "$split" ban12 4200000 18 7 3
"$s/check-dag.sh"
"$s/seed-dag.sh"
POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=22 DIRECT=1 LIST=staged21 "$split" stageseed1 170000000 21 10 2
QUIET_LIMIT=18 "$split" stagemini8 8400000 18 7 3
SOLVER=build/contest/wide QUIET_LIMIT=22 DIRECT=1 "$split" stagew17 380000000 21 10 2
WHITE_PROBE=1 FROM=stagemini8 QUIET_LIMIT=18 "$split" ban13 5500000 18 7 3
POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=4 QUIET_LIMIT=18 DIRECT=1 LIST=stageseeda "$split" stageseed2 255000000 22 7 3
POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageseeda "$split" stageseed3 255000000 22 6 0
QUIET_LIMIT=18 "$split" stagemini9 14000000 18 7 3
SOLVER=build/contest/wide QUIET_LIMIT=22 "$split" stageq27 120000000 21 10 2
WHITE_PROBE=1 FROM=stagemini9 QUIET_LIMIT=18 "$split" ban14 8200000 18 7 3
REPACK=1 POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageseeda "$split" stageseed4 180000000 22 6 0
QUIET_LIMIT=18 "$split" stagemini10 10400000 18 7 3
WHITE_PROBE=1 FROM=stagemini10 QUIET_LIMIT=18 "$split" ban15 16200000 19 7 3
QUIET_LIMIT=18 "$split" stagemini11 17500000 18 7 3
REPACK=1 POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=20 DIRECT=1 LIST=stageseedb "$split" stageseed5 184000000 22 10 2
WHITE_PROBE=1 FROM=stagemini11 QUIET_LIMIT=18 "$split" ban16 7800000 18 7 3
QUIET_LIMIT=18 "$split" stagemini12 71000000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=20 DIRECT=1 LIST=stageseedb "$split" stagegraph1 184000000 22 10 2
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageseeda "$split" stagegraph2 180000000 22 6 0
QUIET_LIMIT=18 "$split" stagemini13 45000000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=staged28 "$split" stagegraph3 285000000 22 6 0
WHITE_PROBE=1 FROM=stagemini12 QUIET_LIMIT=18 "$split" ban17 16000000 19 7 3
WHITE_PROBE=1 FROM=stagemini13 QUIET_LIMIT=18 "$split" ban18 16000000 19 7 3
WHITE_PROBE=1 DIRECT=1 LIST=staged28 SOLVER=build/contest/wide QUIET_LIMIT=22 "$split" ban19 184000000 21 10 2
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=22 DIRECT=1 LIST=staged29 "$split" stagegraph4 82000000 21 10 2
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=18 DIRECT=1 LIST=staged30 "$split" stagegraph5 225000000 22 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=3 PLAIN=1 DIRECT=1 LIST=staged30 "$split" stagegraph6 213000000 22 6 0
QUIET_LIMIT=18 "$split" stagemini14 31000000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=20 DIRECT=1 LIST=stageseedc "$split" stagegraph7 280000000 22 8 2
QUIET_LIMIT=18 "$split" stagemini15 65500000 18 7 3
WHITE_PROBE=1 FROM=stagemini14 QUIET_LIMIT=18 "$split" ban20 11000000 19 7 3
"$s/seed-dag.sh" c1a3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-c1a3.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=20 DIRECT=1 LIST=stageb33 "$split" stagegraph8 145000000 21 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-d2d3.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=20 DIRECT=1 LIST=stageseedd "$split" stagegraph9 151000000 21 7 3
QUIET_LIMIT=18 "$split" stagemini16 25000000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-c1a3.bin SOLVER=build/contest/seeded DISCOUNT=4 PLAIN=1 DIRECT=1 LIST=stageb35u "$split" stagegraph10 213000000 22 6 0
WHITE_PROBE=1 FROM=stagemini15 QUIET_LIMIT=18 "$split" ban21 11800000 19 7 3
"$s/seed-dag.sh" union
QUIET_LIMIT=18 "$split" stagemini17 25000000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=24 DIRECT=1 LIST=stageud1 "$split" stagegraph11 190000000 22 8 3
QUIET_LIMIT=18 "$split" stagemini18 67000000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=24 DIRECT=1 LIST=stageub1 "$split" stagegraph12 193000000 21 10 2
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageud2 "$split" stagegraph13 324000000 23 6 0
WHITE_PROBE=1 FROM=stagemini17 QUIET_LIMIT=18 "$split" ban22 5800000 19 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=18 DIRECT=1 LIST=staged40 "$split" stagegraph14 170000000 22 7 3
QUIET_LIMIT=18 "$split" stagemini19 12600000 18 7 3
CERT_DAG=1 REPACK=1 SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=20 DIRECT=1 LIST=stageb33 "$split" stagecold 145000000 21 7 3
WHITE_PROBE=1 FROM=stagemini19 QUIET_LIMIT=18 "$split" ban23 11600000 19 7 3
WHITE_PROBE=1 FROM=stagemini16 QUIET_LIMIT=18 "$split" ban24 11600000 19 7 3
WHITE_PROBE=1 FROM=stagemini18 QUIET_LIMIT=18 "$split" ban25 11600000 19 7 3
CERT_DAG=1 REPACK=1 SOLVER=build/contest/seeded DISCOUNT=5 QUIET_LIMIT=18 DIRECT=1 LIST=stageb35u "$split" stagecold2 84000000 20 5 1
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=22 DIRECT=1 LIST=staged41 "$split" stagegraph15 267000000 22 10 2
QUIET_LIMIT=18 "$split" stagemini20 15700000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=19 DIRECT=1 LIST=staged42 "$split" stagegraph16 318000000 22 8 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=19 DIRECT=1 LIST=stageb44 "$split" stagegraph17 176000000 22 8 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=19 DIRECT=1 LIST=stageb45 "$split" stagegraph18 120000000 21 8 3
WHITE_PROBE=1 DIRECT=1 LIST=stageb46 SOLVER=build/contest/wide QUIET_LIMIT=22 "$split" ban26 73000000 20 10 2
QUIET_LIMIT=18 "$split" stagemini21 11100000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb48 "$split" stagegraph19 233000000 23 6 0
CERT_DAG=1 REPACK=1 SOLVER=build/contest/seeded DISCOUNT=2 QUIET_LIMIT=17 DIRECT=1 LIST=stageb48 "$split" stagecold3 84000000 20 9 3
WHITE_PROBE=1 FROM=stagemini21 QUIET_LIMIT=18 "$split" ban27 3200000 18 7 3
QUIET_LIMIT=18 "$split" stagemini22 11500000 18 7 3
CERT_DAG=1 REPACK=1 SOLVER=build/contest/seeded DISCOUNT=3 QUIET_LIMIT=20 DIRECT=1 LIST=stageb51 "$split" stagecold4 218000000 22 9 1
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb51 "$split" stagegraph20 241000000 22 6 0
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=18 DIRECT=1 LIST=stageb47 "$split" stagegraph21 285000000 22 10 3
QUIET_LIMIT=18 "$split" stagemini23 12400000 18 7 3
WHITE_PROBE=1 FROM=stagemini22 QUIET_LIMIT=18 "$split" ban28 4200000 18 7 3
WHITE_PROBE=1 FROM=stagemini23 QUIET_LIMIT=18 "$split" ban29 14300000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb53 "$split" stagegraph22 224000000 22 6 0
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb54 "$split" stagegraph23 110000000 21 6 0
QUIET_LIMIT=18 "$split" stagemini24 31800000 18 7 3
QUIET_LIMIT=18 "$split" stagemini25 56000000 18 7 3
FROM=stagegraph23 CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=21 "$split" stagegraph24 215000000 22 10 2
QUIET_LIMIT=18 "$split" stagemini26 18500000 18 7 3
DAG_ONLY=1 CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=19 DIRECT=1 LIST=stageb58 "$split" stagegraph25 123000000 21 8 3
WHITE_PROBE=1 FROM=stagemini26 QUIET_LIMIT=18 "$split" ban30 6200000 18 7 3
QUIET_LIMIT=18 "$split" stagemini27 20100000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb59 "$split" stagegraph26 108000000 21 6 0
DAG_ONLY=1 CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=3 PLAIN=1 DIRECT=1 LIST=stageb60 "$split" stagegraph27 155000000 22 6 0
"$s/seed-dag.sh" refreshed
QUIET_LIMIT=18 "$split" stagemini28 15400000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-refreshed.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb62 "$split" stagegraph28 238000000 22 6 0
QUIET_LIMIT=18 "$split" stagemini29 12500000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-refreshed.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=19 DIRECT=1 LIST=stageb64 "$split" stagegraph29 224000000 22 8 3
WHITE_PROBE=1 FROM=stagemini29 QUIET_LIMIT=18 "$split" ban31 5500000 18 7 3
WHITE_PROBE=1 FROM=stagemini28 QUIET_LIMIT=18 "$split" ban32 5700000 18 7 3
WHITE_PROBE=1 FROM=stagemini25 QUIET_LIMIT=18 "$split" ban33 7600000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-refreshed.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=22 DIRECT=1 LIST=stageb66 "$split" stagegraph30 182000000 22 10 2
QUIET_LIMIT=18 "$split" stagemini30 14300000 18 7 3
DAG_ONLY=1 CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb68 "$split" stagegraph31 190000000 22 6 0
WHITE_PROBE=1 DIRECT=1 LIST=stageb68 QUIET_LIMIT=18 "$split" ban34 34000000 20 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-refreshed.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb69 "$split" stagegraph32 188000000 22 6 0
WHITE_PROBE=1 FROM=stagemini30 QUIET_LIMIT=18 "$split" ban35 4900000 18 7 3
DAG_ONLY=1 CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb71 "$split" stagegraph33 207000000 22 6 0
QUIET_LIMIT=18 "$split" stagemini31 24000000 18 7 3
QUIET_LIMIT=18 "$split" stagemini32 25100000 18 7 3
WHITE_PROBE=1 FROM=stagemini31 QUIET_LIMIT=18 "$split" ban36 13500000 18 7 3
QUIET_LIMIT=18 "$split" stagemini33 13500000 18 7 3
WHITE_PROBE=1 FROM=stagemini32 QUIET_LIMIT=18 "$split" ban37 5800000 18 7 3
QUIET_LIMIT=18 "$split" stagemini34 27000000 18 7 3
WHITE_PROBE=1 FROM=stagemini33 QUIET_LIMIT=18 "$split" ban38 6700000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-refreshed.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb74 "$split" stagegraph34 120000000 21 6 0
QUIET_LIMIT=18 "$split" stagemini35 22500000 18 7 3
WHITE_PROBE=1 FROM=stagemini34 QUIET_LIMIT=18 "$split" ban39 7900000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-refreshed.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb76 "$split" stagegraph35 225000000 22 6 0
QUIET_LIMIT=18 "$split" stagemini36 18600000 18 7 3
WHITE_PROBE=1 FROM=stagemini35 QUIET_LIMIT=18 "$split" ban40 9800000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-refreshed.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb78 "$split" stagegraph36 215000000 22 6 0
DAG_ONLY=1 CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb80 "$split" stagegraph37 191000000 22 6 0
WHITE_PROBE=1 FROM=stagemini36 QUIET_LIMIT=18 "$split" ban41 8200000 18 7 3
"$s/fuse.sh"
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-refreshed.bin SOLVER=build/contest/seeded DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb81 "$split" stagegraph38 154000000 21 6 0
QUIET_LIMIT=18 "$split" stagemini37 14500000 18 7 3
CERT_DAG=1 REPACK=1 POOL=build/dag-seed-refreshed.bin SOLVER=build/contest/seeded DISCOUNT=4 PLAIN=1 DIRECT=1 LIST=stageb82 "$split" stagegraph39 226000000 23 6 0
QUIET_LIMIT=18 "$split" stagemini38 22800000 18 7 3
"$s/closed.sh"
CERT_DAG=1 CLOSED_BITS=21 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-fused.bin SOLVER=build/contest/closed DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb82 "$split" stagegraph40 230000000 22 6 0
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=13 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/closed DISCOUNT=2 QUIET_LIMIT=20 DIRECT=1 LIST=stageb82 "$split" stagegraph41 230000000 22 8 3
WHITE_PROBE=1 FROM=stagemini37 QUIET_LIMIT=18 "$split" ban42 6200000 18 7 3
WHITE_PROBE=1 FROM=stagemini38 QUIET_LIMIT=18 "$split" ban43 38000000 19 8 2
QUIET_LIMIT=18 "$split" stagemini39 19300000 18 7 3
WHITE_PROBE=1 FROM=stagemini39 QUIET_LIMIT=18 "$split" ban44 18000000 19 9 2
CERT_DAG=1 CLOSED_BITS=21 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-fused.bin SOLVER=build/contest/closed DISCOUNT=1 QUIET_LIMIT=21 DIRECT=1 LIST=stageb84 "$split" stagegraph42 148000000 21 10 2
DAG_ONLY=1 CERT_DAG=1 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/seeded DISCOUNT=1 QUIET_LIMIT=21 DIRECT=1 LIST=stageb85 "$split" stagegraph43 79000000 21 10 2
QUIET_LIMIT=18 "$split" stagemini40 24300000 18 7 3
WHITE_PROBE=1 FROM=stagemini40 QUIET_LIMIT=18 "$split" ban45 95000000 20 9 2
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=41 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/closed DISCOUNT=8 PLAIN=1 DIRECT=1 LIST=stageb86 "$split" stagegraph44 188000000 22 5 0
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=7 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-fused.bin SOLVER=build/contest/closed DISCOUNT=2 QUIET_LIMIT=16 DIRECT=1 LIST=stageb86 "$split" stagegraph45 158000000 22 9 1
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=0 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/closed DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb87 "$split" stagegraph46 160000000 22 6 0
CERT_DAG=1 CLOSED_BITS=21 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-fused.bin SOLVER=build/contest/closed DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb87 "$split" stagegraph47 472000000 23 6 0
QUIET_LIMIT=18 "$split" stagemini41 29000000 18 7 3
WHITE_PROBE=1 FROM=stagemini41 QUIET_LIMIT=18 "$split" ban46 44000000 20 10 2
QUIET_LIMIT=18 "$split" stagemini42 20300000 18 7 3
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=7 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/closed DISCOUNT=2 QUIET_LIMIT=16 DIRECT=1 LIST=stageb90 "$split" stagegraph48 219000000 22 9 1
QUIET_LIMIT=18 "$split" stagemini43 47200000 20 8 2
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=19 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/closed DISCOUNT=1 QUIET_LIMIT=21 DIRECT=1 LIST=stageb89 "$split" stagegraph49 414000000 23 10 2
CERT_DAG=1 CLOSED_BITS=21 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-fused.bin SOLVER=build/contest/closed DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb91 "$split" stagegraph50 197000000 22 6 0
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=7 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/closed DISCOUNT=2 QUIET_LIMIT=16 DIRECT=1 LIST=stageb92 "$split" stagegraph51 140000000 22 9 1
WHITE_PROBE=1 FROM=stagemini42 QUIET_LIMIT=18 "$split" ban47 15600000 19 8 2
SOLVER=build/contest/wide QUIET_LIMIT=25 DIRECT=1 LIST=stageb91 "$split" stagewide23 235000000 21 8 1
QUIET_LIMIT=18 "$split" stagemini44 24300000 18 7 3
"$s/frozen.sh"
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=7 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/frozen DISCOUNT=2 QUIET_LIMIT=16 DIRECT=1 LIST=stageb93 "$split" stagegraph52 208000000 22 9 1
CERT_DAG=1 CLOSED_BITS=21 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-fused.bin SOLVER=build/contest/frozen DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb93 "$split" stagegraph53 250000000 22 6 0
WHITE_PROBE=1 FROM=stagemini44 QUIET_LIMIT=18 "$split" ban48 21000000 19 8 2
CERT_DAG=1 CLOSED_BITS=20 MOVE_ORDER=11 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-fused.bin SOLVER=build/contest/frozen DISCOUNT=2 QUIET_LIMIT=18 DIRECT=1 LIST=stageb95 "$split" stagegraph54 92600000 21 7 3
CERT_DAG=1 CLOSED_BITS=21 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-fused.bin SOLVER=build/contest/frozen DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb87 "$split" stagegraph55 635000000 23 6 0
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=0 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/frozen DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb87 "$split" stagegraph56 492000000 23 6 0
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=83 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/frozen DISCOUNT=4 QUIET_LIMIT=23 DIRECT=1 LIST=stageb96 "$split" stagegraph57 128000000 21 9 2
QUIET_LIMIT=18 "$split" stagemini45 17600000 18 7 3
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=0 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/frozen DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb97 "$split" stagegraph58 210000000 22 6 0
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=43 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-fused.bin SOLVER=build/contest/frozen DISCOUNT=4 QUIET_LIMIT=19 DIRECT=1 LIST=stageb97 "$split" stagegraph59 324000000 23 6 0
WHITE_PROBE=1 FROM=stagemini45 QUIET_LIMIT=18 "$split" ban49 5700000 18 7 3
CERT_DAG=1 CLOSED_BITS=22 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-fused.bin SOLVER=build/contest/frozen DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb99 "$split" stagegraph60 968000000 24 6 0
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=43 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/frozen DISCOUNT=4 QUIET_LIMIT=19 DIRECT=1 LIST=stageb101 "$split" stagegraph61 72200000 21 6 0
QUIET_LIMIT=18 "$split" stagemini46 18500000 18 7 3
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=21 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/frozen DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb102 "$split" stagegraph62 414000000 23 7 1
"$s/fuse.sh" late
WHITE_PROBE=1 FROM=stagemini46 QUIET_LIMIT=18 "$split" ban50 6100000 18 7 3
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=7 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/frozen DISCOUNT=2 QUIET_LIMIT=17 DIRECT=1 LIST=stageb103 "$split" stagegraph63 59500000 20 8 1
CERT_DAG=1 CLOSED_BITS=21 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-late.bin SOLVER=build/contest/frozen DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb102 "$split" stagegraph64 293000000 22 6 0
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=19 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-late.bin SOLVER=build/contest/frozen DISCOUNT=2 QUIET_LIMIT=20 DIRECT=1 LIST=stageb104 "$split" stagegraph65 84100000 21 9 2
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=0 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-late.bin SOLVER=build/contest/frozen DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb106 "$split" stagegraph66 60300000 20 6 0
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=9 REPACK=1 SOLVER=build/contest/frozen DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageb102 "$split" stagegraph67 272000000 23 6 0
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=9 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-late.bin SOLVER=build/contest/frozen DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageb102 "$split" stagegraph68 232000000 22 6 0
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=31 REPACK=1 SOLVER=build/contest/frozen DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageb107 "$split" stagegraph69 612000000 23 6 0
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=85 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-late.bin SOLVER=build/contest/frozen DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageb107 "$split" stagegraph70 263000000 23 9 0
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=117 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-late.bin SOLVER=build/contest/frozen DISCOUNT=3 QUIET_LIMIT=19 DIRECT=1 LIST=stageb107 "$split" stagegraph71 133000000 22 11 2
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=9 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-late.bin SOLVER=build/contest/frozen DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageb108 "$split" stagegraph72 428000000 23 6 0
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=71 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-late.bin SOLVER=build/contest/frozen DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageb108 "$split" stagegraph73 280000000 23 6 0
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=123 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-late.bin SOLVER=build/contest/frozen DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb108 "$split" stagegraph74 280000000 23 9 0
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=15 REPACK=1 SOLVER=build/contest/frozen DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageb108 "$split" stagegraph75 526000000 23 6 0
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=9 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-late.bin SOLVER=build/contest/frozen DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageb109 "$split" stagegraph76 145000000 22 6 0
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=9 REPACK=1 POOL=build/dag-seed-union.bin SOLVER=build/contest/frozen DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb109 "$split" stagegraph77 86500000 21 6 0
QUIET_LIMIT=18 "$split" stagemini47 23700000 18 7 3
DAG_ONLY=1 CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=63 REPACK=1 SOLVER=build/contest/frozen DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageb110 "$split" stagegraph78 168000000 22 6 0
WHITE_PROBE=1 FROM=stagemini47 QUIET_LIMIT=18 "$split" ban51 19800000 18 7 3
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=33 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-late.bin SOLVER=build/contest/frozen DISCOUNT=2 PLAIN=1 DIRECT=1 LIST=stageb111 "$split" stagegraph79 785000000 23 6 0
CERT_DAG=1 CLOSED_BITS=21 MOVE_ORDER=9 REPACK=1 DAG_ONLY=1 POOL=build/dag-seed-late.bin SOLVER=build/contest/frozen DISCOUNT=1 PLAIN=1 DIRECT=1 LIST=stageb112 "$split" stagegraph80 93800000 21 6 0
QUIET_LIMIT=18 "$split" stagemini48 27800000 18 7 3
"$s/relay43.sh"
KEYS="c1a3 g2g3" "$s/lift.sh"
"$s/pack-selected.sh"
fen=$(build/paths fen "$(sed -n 5p tests/harder.fen)" c7c5 b4c5 a7a5 c5c6 b8c6 g2g3)
build/hard-merge "$fen" build/focus-g2g3.json >build/focus-g2g3-min.json
build/replay "$fen" build/focus-g2g3-min.json
