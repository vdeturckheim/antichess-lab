#!/usr/bin/env bash
set -euo pipefail
d=build/knight
s=bench/knight
mkdir -p "$d"
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
u='c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7'
for p in "$u c7a7 a8a7" "$u c7c8 a8c8";do build/paths moves "$start" $p|while read -r w;do echo "$p $w";done;done |DEPTH=19 MOVE_ORDER=0 "$s/wave.sh" kTest 10400000 19 8 2 black
awk -F, '$5=="unknown"{print $4}' "$d/kTest/data"|while read -r p;do build/paths moves "$start" $p|while read -r b;do echo "$p $b";done;done |DEPTH=19 MOVE_ORDER=0 "$s/wave.sh" kMap 4900000 18 8 2 white
awk -F, '$2==15||$2==16||$2==8{print $4}' "$d/kMap/data"|MOVE_ORDER=9 "$s/wave.sh" kThree 262000000 22 6 0 white
awk -F, '$5=="unknown"{print $4}' "$d/kMap/data"|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done |DEPTH=19 MOVE_ORDER=0 "$s/wave.sh" kFlow 6280000 18 8 2 white
awk '$1==46||$1==61{$1="";sub(/^ /,"");print}' "$d/kFlow/list"|MOVE_ORDER=9 "$s/wave.sh" kDuo 282000000 23 6 0 white
awk '$1==46||$1==61{$1="";sub(/^ /,"");print}' "$d/kFlow/list"|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" kPairs 7490000 18 8 2 white
awk '$1==69||$1==74||$1==82||$1==5||$1==11{$1="";sub(/^ /,"");print}' "$d/kFlow/list"|MOVE_ORDER=117 DISCOUNT=2 "$s/wave.sh" kOptions 156000000 22 6 0 white
awk -F, '$5=="unknown"&&($2<=18||$2>=39){print $4}' "$d/kPairs/data"|MOVE_ORDER=9 "$s/wave.sh" kHands 98700000 21 6 0 white
awk '$1==6||$1==7||($1>=10&&$1<=13)||$1>=16{$1="";sub(/^ /,"");print}' "$d/kHands/list"|MOVE_ORDER=117 DISCOUNT=2 "$s/wave.sh" kTwo 169000000 22 6 0 white
cut -d' ' -f2- "$d/kTwo/list" |while read -r p;do build/paths moves "$start" $p|while read -r w;do echo "$p $w";done;done |DEPTH=19 MOVE_ORDER=0 "$s/wave.sh" kDeny 7100000 18 8 2 black
if [[ ${AUDIT:-0} != 1 ]];then "$s/build.sh";"$s/rank.sh" run;fi
tail -2 "$d/kThree/list"|cut -d' ' -f2- |MOVE_ORDER=593 DISCOUNT=1 "$s/wave.sh" kPass 278000000 22 6 1 white
while read -r i p;do head -2 "$d/score$i"|while read -r w rest;do build/paths moves "$start" $p "$w" |while read -r b;do echo "$p $w $b";done;done;done <"$d/kTwo/list"|MOVE_ORDER=9 "$s/wave.sh" kRank 16400000 19 6 0 white
awk '$1==1||$1==7||$1==33||$1==38||$1==52||$1==71{$1="";sub(/^ /,"");print}' "$d/kRank/list"|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w" |while read -r b;do echo "$p $w $b";done;done;done |MOVE_ORDER=9 "$s/wave.sh" kLine 16700000 19 6 0 white
awk '$1==77||$1==78||$1==119{$1="";sub(/^ /,"");print}' "$d/kRank/list" |MOVE_ORDER=9 "$s/wave.sh" kQuiet 294000000 22 6 0 white
awk '$1==40||$1==51||$1==55||$1==56||$1==79||$1==120||$1==146||$1==153||$1==188||$1==83||$1==87||$1==88||$1==129||$1==130||$1==144{$1="";sub(/^ /,"");print}' "$d/kRank/list"|MOVE_ORDER=9 "$s/wave.sh" kSurge 154000000 22 6 0 white
awk '$1==19||$1==33||$1==50||$1==51{$1="";sub(/^ /,"");print}' "$d/kLine/list" |MOVE_ORDER=9 "$s/wave.sh" kFocus 146000000 21 6 0 white
if [[ ${AUDIT:-0} != 1 ]];then mkdir -p "$d/priority";awk '$1==77||$1==78||$1==119{print}' "$d/kRank/list" | xargs -r -P 2 --process-slot-var=slot -L1 "$s/rank.sh" worker;fi
if [[ ${AUDIT:-0} != 1 && ! -x "$d/solver" ]];then "$s/white-dag.sh";fi
awk '$1==79||$1==124||$1==133{$1="";sub(/^ /,"");print}' "$d/kRank/list"|WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" kGraphOne 118000000 22 6 0 white
awk '$1==83||$1==87||$1==88||$1==124||$1==129||$1==130||$1==144||$1==188{$1="";sub(/^ /,"");print}' "$d/kRank/list"|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w" |while read -r b;do echo "$p $w $b";done;done;done |WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" kGraphTwo 27800000 20 6 0 white
if [[ ${AUDIT:-0} != 1 ]];then awk '$1==40||$1==51||$1==146||$1==153||$1==133{print}' "$d/kRank/list" | xargs -r -P 3 --process-slot-var=slot -L1 "$s/rank.sh" worker;fi
awk -F, '$5=="unknown"&&$2!=74{print $4}' "$d/kGraphTwo/data"|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w" |while read -r b;do echo "$p $w $b";done;done;done |WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" kGraphThree 25800000 20 6 0 white
{ sed -n '1p' "$d/kFocus/list";sed -n '74p' "$d/kGraphTwo/list"; }|cut -d' ' -f2- |WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" kGraphVault 218000000 21 6 0 white
awk -F, '$5=="unknown"{print $4}' "$d/kGraphThree/data" |WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" kGraphFour 187000000 22 6 0 white
for i in 40 51 77 78 119 133 146 153;do p=$(sed -n "${i}p" "$d/kRank/list"|cut -d' ' -f2-);head -4 "$d/score$i"|while read -r w rest;do build/paths moves "$start" $p "$w" |while read -r b;do echo "$p $w $b";done;done;done |WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" kGraphFive 11700000 18 6 0 white
awk -F, '$5=="unknown"&&$2!=22{print $4}' "$d/kGraphThree/data"|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w" |while read -r b;do echo "$p $w $b";done;done;done |WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" kGraphSix 30800000 20 6 0 white
awk '$1==1||$1==22||$1==65||$1==88||$1==91||$1==140||$1==164||$1==181{$1="";sub(/^ /,"");print}' "$d/kGraphFive/list"|WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" kGraphSeven 164000000 22 6 0 white
awk '$1==1||$1==4||$1==18||$1==23||$1==25||$1==28||$1==34||$1==39||$1==41{$1="";sub(/^ /,"");print}' "$d/kGraphSix/list"|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w" |while read -r b;do echo "$p $w $b";done;done;done |WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" kGraphEight 53500000 21 6 0 white
awk '$1==136||$1==137||$1==138||$1==139||$1==114||$1==115{$1="";sub(/^ /,"");print}' "$d/kGraphFive/list"|WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" kGraphNine 118000000 22 6 0 white
awk '$1==65||$1==88||$1==1||$1==22{$1="";sub(/^ /,"");print}' "$d/kGraphFive/list"|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done |WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" kGraphTen 27100000 20 6 0 white
