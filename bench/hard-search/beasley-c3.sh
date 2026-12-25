#!/usr/bin/env bash
# Follow-up on 2.c3. Reuses completed beasley.sh trials as checkpoints.
set -euo pipefail
s=bench/hard-search
export CORES=${CORES:-'0 1 2 3'}
unset FROM LIST DIRECT LINES FOCUS_INPUTS WHITE_PROBE RESET_LAYER QUIET_LIMIT POOL
export CERT_DAG=1 DAG_ONLY=1 REPACK=1 PLAIN=1 CLOSED_BITS=21 MOVE_ORDER=9 DISCOUNT=1 SOLVER=build/contest/frozen
awk 'NR==8||NR==328{$1="";sub(/^ /,"");print}' build/split-ash42/inputs >build/ash44.lines
DIRECT=1 LINES=build/ash44.lines MOVE_ORDER=0 DISCOUNT=2 "$s/splitdag.sh" ash44 272000000 22 6 0
awk 'NR==2||NR==3||NR==4||NR==8||NR==9||NR==13||NR==14{$1="";sub(/^ /,"");print}' build/split-ash39/inputs >build/ash45.lines
DIRECT=1 LINES=build/ash45.lines MOVE_ORDER=117 DISCOUNT=2 "$s/splitdag.sh" ash45 195000000 22 6 0
awk -F, '$4=="unknown"&&$13!=0{print "6 "$3}' build/split-ash28/results.csv |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash46.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash46 8750000 18 8 2
awk 'NR==17||NR==30||NR==32{$1="";sub(/^ /,"");print}' build/split-ash46/inputs >build/ash47.lines
DIRECT=1 LINES=build/ash47.lines POOL=build/ash-pool.bin MOVE_ORDER=9 "$s/splitdag.sh" ash47 214000000 22 6 0
cat build/ash47.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash48.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash48 9960000 18 8 2
awk 'NR==20||NR==32{$1="";sub(/^ /,"");print}' build/split-ash48/inputs >build/ash49.lines
DIRECT=1 LINES=build/ash49.lines POOL=build/ash-pool.bin MOVE_ORDER=9 "$s/splitdag.sh" ash49 152000000 21 6 0
cat build/ash49.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash50.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash50 14700000 18 8 2
awk 'NR==245||NR==356||NR==358||NR==177{$1="";sub(/^ /,"");print}' build/split-ash48/inputs >build/ash51.lines
DIRECT=1 LINES=build/ash51.lines POOL=build/ash-pool.bin MOVE_ORDER=9 "$s/splitdag.sh" ash51 175000000 22 6 0
awk -F, '$3~/h6f5 h4h7 h8h7 g2g3 f5g3/&&$4=="unknown"{print "6 "$3}' build/split-ash48/results.csv >build/ash52.lines
DIRECT=1 LINES=build/ash52.lines POOL=build/ash-pool.bin MOVE_ORDER=9 "$s/splitdag.sh" ash52 119000000 21 6 0
cat build/ash51.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash53.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash53 9410000 18 8 2
awk 'NR!=2&&NR!=3' build/ash52.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash54.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash54 20200000 18 8 2
awk '/e1f2 b7g2/{$1="";sub(/^ /,"");print}' build/split-ash53/inputs >build/ash55.lines
DIRECT=1 LINES=build/ash55.lines POOL=build/ash-pool.bin MOVE_ORDER=9 "$s/splitdag.sh" ash55 184000000 21 6 0
tail -1 build/ash55.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash56.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash56 13200000 18 8 2
awk 'NR==1{$1="";sub(/^ /,"");print}' build/split-ash50/inputs >build/ash57.lines
DIRECT=1 LINES=build/ash57.lines MOVE_ORDER=0 DISCOUNT=2 "$s/splitdag.sh" ash57 380000000 23 6 0
cat build/ash57.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash58.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash58 12800000 18 8 2
awk 'NR==2{$1="";sub(/^ /,"");print}' build/split-ash58/inputs >build/ash59.lines
DIRECT=1 LINES=build/ash59.lines MOVE_ORDER=9 POOL=build/ash-pool.bin "$s/splitdag.sh" ash59 238000000 22 6 0
awk 'NR==208||NR==255||NR==257{$1="";sub(/^ /,"");print}' build/split-ash58/inputs >build/ash60.lines
DIRECT=1 LINES=build/ash60.lines MOVE_ORDER=9 POOL=build/ash-pool.bin "$s/splitdag.sh" ash60 185000000 22 6 0
{ cat build/ash59.lines;head -1 build/ash60.lines; } |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash61.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash61 11800000 18 8 2
if [[ ${AUDIT:-0} != 1 ]];then
  shopt -s nullglob
  awk '$3=="c2c3"' build/split-ash{1..50}/*.row build/split-ash{52,54,55,58}/*.row | LC_ALL=C sort -u >build/ash-c3.plan
  build/contest/fuse "$(sed -n 6p tests/harder.fen)" 22 build/ash-c3.bin <build/ash-c3.plan 2>build/ash-c3.log
fi
awk 'NR==1||NR==111{$1="";sub(/^ /,"");print}' build/split-ash61/inputs >build/ash62.lines
DIRECT=1 LINES=build/ash62.lines POOL=build/ash-pool.bin MOVE_ORDER=9 "$s/splitdag.sh" ash62 221000000 22 6 0
{ awk 'NR==105{$1="";sub(/^ /,"");print}' build/split-ash58/inputs;awk 'NR==291||NR==293{$1="";sub(/^ /,"");print}' build/split-ash61/inputs; } >build/ash63.lines
DIRECT=1 LINES=build/ash63.lines MOVE_ORDER=9 POOL=build/ash-c3.bin "$s/splitdag.sh" ash63 204000000 22 6 0
DIRECT=1 LINES=build/ash57.lines MOVE_ORDER=9 DISCOUNT=1 POOL=build/ash-c3.bin "$s/splitdag.sh" ash64 367000000 23 6 0
cat build/ash62.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash65.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash65 9400000 18 8 2
awk 'NR==295||NR==308{$1="";sub(/^ /,"");print}' build/split-ash61/inputs >build/ash66.lines
DIRECT=1 LINES=build/ash66.lines MOVE_ORDER=9 POOL=build/ash-c3.bin "$s/splitdag.sh" ash66 235000000 22 6 0
awk 'NR==327||NR==277||NR==786{$1="";sub(/^ /,"");print}' build/split-ash53/inputs >build/ash67.lines
DIRECT=1 LINES=build/ash67.lines MOVE_ORDER=9 POOL=build/ash-c3.bin "$s/splitdag.sh" ash67 197000000 22 6 0
head -1 build/ash66.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash68.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash68 12800000 18 8 2
awk 'NR==103||NR==273||NR==275||NR==368{$1="";sub(/^ /,"");print}' build/split-ash65/inputs >build/ash69.lines
DIRECT=1 LINES=build/ash69.lines MOVE_ORDER=9 POOL=build/ash-c3.bin "$s/splitdag.sh" ash69 163000000 22 6 0
awk 'NR==1||NR==4' build/ash69.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash70.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash70 10300000 18 8 2
awk 'NR==225||NR==238{$1="";sub(/^ /,"");print}' build/split-ash58/inputs >build/ash71.lines
DIRECT=1 LINES=build/ash71.lines MOVE_ORDER=9 POOL=build/ash-c3.bin "$s/splitdag.sh" ash71 125000000 21 6 0
head -1 build/ash63.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash72.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash72 10800000 18 8 2
awk 'NR==86||NR==241||NR==243{$1="";sub(/^ /,"");print}' build/split-ash70/inputs >build/ash73.lines
DIRECT=1 LINES=build/ash73.lines MOVE_ORDER=9 POOL=build/ash-c3.bin "$s/splitdag.sh" ash73 138000000 21 6 0
head -1 build/ash73.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash74.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash74 14500000 18 8 2
awk 'NR==60||NR==61||NR==68||NR==171{$1="";sub(/^ /,"");print}' build/split-ash74/inputs >build/ash75.lines
DIRECT=1 LINES=build/ash75.lines MOVE_ORDER=9 POOL=build/ash-c3.bin "$s/splitdag.sh" ash75 129000000 21 6 0
cat build/ash75.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash76.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash76 6500000 18 8 2
awk 'NR==1||NR==18||NR==19{$1="";sub(/^ /,"");print}' build/split-ash76/inputs >build/ash77.lines
DIRECT=1 LINES=build/ash77.lines MOVE_ORDER=9 POOL=build/ash-c3.bin "$s/splitdag.sh" ash77 123000000 21 6 0
cat build/ash77.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash78.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash78 6640000 18 8 2
{ awk 'NR==161||NR==210||NR==211{$1="";sub(/^ /,"");print}' build/split-ash78/inputs;awk 'NR==217||NR==219{$1="";sub(/^ /,"");print}' build/split-ash76/inputs; } >build/ash79.lines
DIRECT=1 LINES=build/ash79.lines MOVE_ORDER=9 POOL=build/ash-c3.bin "$s/splitdag.sh" ash79 84300000 21 6 0
tail -2 build/ash79.lines |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash80.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash80 3240000 18 8 2
awk 'NR==211{$1="";sub(/^ /,"");print}' build/split-ash78/inputs |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash81.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash81 4500000 18 8 2
awk 'NR==2{$1="";sub(/^ /,"");print}' build/split-ash81/inputs |while read row prefix;do build/paths moves "$(sed -n 6p tests/harder.fen)" $prefix |while read m;do echo "6 $prefix $m";done;done >build/ash82.lines
FOCUS_INPUTS=build MOVE_ORDER=0 PLAIN=0 QUIET_LIMIT=18 CLOSED_BITS=18 "$s/splitdag.sh" ash82 3190000 18 8 2
if [[ ${AUDIT:-0} == 1 ]];then exit 0;fi
"$s/beasley-join.sh" c3
{
  printf 'wave,'
  head -1 build/split-ash44/results.csv
  for i in $(seq 44 82);do
    awk -F, -v name=ash$i 'NR>1{print name","$0}' "build/split-ash$i/results.csv"
  done
} |gzip -nc9 >build/beasley-c3/trials.csv.gz
