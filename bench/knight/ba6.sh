#!/usr/bin/env bash
# Continuation after the first Swiss Knight search checkpoint.
set -euo pipefail
d=build/knight
s=bench/knight
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
awk '$1==171||$1==202||$1==222||$1==308||$1==325||$1==379||$1==86||$1==99{$1="";sub(/^ /,"");print}' "$d/kGraphTen/list"|WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" bGraphA 247000000 22 6 0 white
awk -F, '$2>=886&&$2<=904&&$5=="unknown"{print $4}' "$d/kGraphTen/data"|WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" bGraphB 159000000 22 6 0 white
awk '$1==1||$1==5||$1==9||$1==11{$1="";sub(/^ /,"");print}' "$d/kGraphEight/list"|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done |WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" bGraphC 28200000 20 6 0 white
awk '$1==3||$1==9||$1==11||$1==6{$1="";sub(/^ /,"");print}' "$d/kGraphEight/list"|WGRAPH=1 MOVE_ORDER=117 DISCOUNT=2 "$s/wave.sh" bGraphD 236000000 22 6 0 white
awk '$1==1||$1==12||$1==40||$1==49{$1="";sub(/^ /,"");print}' "$d/bGraphC/list"|WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" bGraphE 226000000 22 6 0 white
if [[ ${AUDIT:-0} != 1 ]];then "$s/harvest-build.sh";fi
{ awk -F, '$5=="unknown"{print $4}' "$d/bGraphB/data";sed -n '114p;140p' "$d/kGraphFive/list"|cut -d' ' -f2-;sed -n '22p' "$d/kGraphThree/list"|cut -d' ' -f2-;sed -n '74p' "$d/kGraphTwo/list"|cut -d' ' -f2-; } |"$s/advance.sh" bGraphHarvest 69200000 21 9 1 0 2
awk -F, '$5=="unknown"&&$2>=23&&$2<=39{print $4}' "$d/bGraphC/data" |"$s/advance.sh" bGraphH2 97400000 21 117 1 0 2
awk '$1==40||$1==42||$1==49||$1==51{$1="";sub(/^ /,"");print}' "$d/bGraphC/list" |"$s/advance.sh" bGraphH3 121000000 22 117 1 0 3
for i in 1 2 3 4 5 6 7 8 9 10;do awk '{key=$(NF-1);a[key]++;t[NR]=$0;k[NR]=key}END{for(x in a)if(!min||min>a[x])min=a[x];for(j=1;j<=NR;j++)if(a[k[j]]==min)print t[j]}' "$d/bGraphHarvest/$i.open";done |"$s/advance.sh" bGraphH4 32400000 20 9 1 0 2
{ cat "$d/bGraphHarvest/10.open";sed -n '1p;12p' "$d/bGraphC/list"|cut -d' ' -f2-; }|"$s/advance.sh" bGraphH5 211000000 22 593 1 1 4
cat "$d/bGraphH2/open" |"$s/distinct.sh" six |"$s/advance.sh" bGraphH6 73400000 21 9 1 0 2
awk '$1==69||$1==74||$1==82{$1="";sub(/^ /,"");print}' "$d/kFlow/list"|"$s/advance.sh" bGraphAlt 137000000 22 9 1 0 4
awk '$1==74||$1==82{$1="";sub(/^ /,"");print}' "$d/kFlow/list"|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done |WGRAPH=1 MOVE_ORDER=9 "$s/wave.sh" bGraphAltB 32600000 20 6 0 white
cat "$d"/bGraphH4/{53,54,55}.open |"$s/distinct.sh" seven |"$s/advance.sh" bGraphH7 124000000 22 9 1 0 2
awk -F, '$2>=867&&$2<=885&&$5=="unknown"{print $4}' "$d/kGraphTen/data"|"$s/advance.sh" bGraphH8 178000000 22 117 1 1 2
{ tail -3 "$d/bGraphH5/1.open";head -2 "$d/bGraphH5/3.open";cat "$d/bGraphH7/2.open"; }|"$s/distinct.sh" nine|"$s/advance.sh" bGraphH9 142000000 22 9 1 0 3
awk -F, '$8+$9==0{print $3}' "$d"/bGraph{H4,H6}/csv "$d"/bGraphH9/{1,2,3}.csv |"$s/distinct.sh" counter|MOVE_ORDER=9 "$s/wave.sh" bBlack 34400000 20 6 0 black
{ cat "$d/bGraphH7/1.open";cat "$d/bGraphH3/1.open";head -4 "$d/bGraphH3/3.open";cat "$d/bGraphH3/4.open"; }|"$s/distinct.sh" ten |"$s/advance.sh" bGraphH10 103000000 22 9 1 0 3
{ awk '$(NF-1)=="g1e2"{print}' "$d/bGraphAlt/1.open";cat "$d/bGraphAlt/2.open" "$d/bGraphAlt/3.open"; }|"$s/distinct.sh" eleven |"$s/advance.sh" bGraphH11 112000000 22 9 1 0 3
cat "$d"/bGraphH7/{5,6}.open "$d"/bGraphH9/6.open |"$s/distinct.sh" twelve |"$s/advance.sh" bGraphH12 195000000 22 9 1 0 3
{ sed -n '3,4p' "$d/bGraphH12/list";sed -n '1p' "$d/bGraphH10/list"; }|cut -d' ' -f2-|while read -r p;do build/paths moves "$start" $p |while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done|"$s/distinct.sh" thirteen|"$s/advance.sh" bGraphH13 132000000 22 117 1 0 2
{ cat "$d/bGraphH7/3.open" "$d/bGraphH10/5.open";head -1 "$d/bGraphH10/2.open"; }|"$s/advance.sh" bGraphH14 193000000 22 9 1 0 3
{ cat "$d/bGraphH10/1.open";sed -n '3p' "$d/bGraphH13/list"|cut -d' ' -f2-; }|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done |"$s/distinct.sh" fifteen |"$s/advance.sh" bGraphH15 69400000 21 9 1 0 3
cat "$d"/bGraphH11/{1,2,3,4,5,6}.open "$d"/bGraphH15/4.open |"$s/distinct.sh" sixteen |"$s/advance.sh" bGraphH16 116000000 22 9 1 0 3
cat "$d"/bGraphH16/open "$d"/bGraphH15/open "$d"/bGraphH13/open |"$s/distinct.sh" seventeen |"$s/advance.sh" bGraphH17 126000000 22 117 1 0 2
if [[ ${AUDIT:-0} != 1 ]];then "$s/white-pool.sh";fi
{ p='c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6'; for t in 'h8g8 d2c2 d7c5' 'h8g8 d2c2 g8h8' 'h8g8 d2d1 d7c5 b4c5 g7g5' 'h8g8 d2d1 d7c5 b4c5 e8d7' 'g7g6 e2e4 e7f5 e4f5 f8b4 f5e6 b4d2 e6d7 e8d7' 'g7g6 e2e4 e7d5 e4d5 f8b4 d5e6 b4d2 e6d7 e8d7';do echo "$p $t";done;sed -n '1p;5p' "$d/bGraphC/list"|cut -d' ' -f2-;cat "$d"/bGraphH13/open "$d"/bGraphH15/open; }|"$s/distinct.sh" eighteen |WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH18 212000000 22 593 1 1 4
{ sed -n '5p' "$d/bGraphC/list"|cut -d' ' -f2-;echo 'c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6 g7g6 e2e4 e7f5 e4f5 f8b4 f5e6 b4d2 e6d7 e8d7'; }|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done |WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH19 68400000 21 9 1 0 2
awk -F, '$8+$9==0&&$2<=18{print $3}' "$d"/bGraphH19/{16,17,18}.csv |MOVE_ORDER=9 "$s/wave.sh" bBlack2 32000000 20 6 0 black
cat "$d"/bGraphH17/{53,57,58}.open |WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH20 104000000 21 9 1 0 5
sed -n '5p;7p' "$d/bGraphH18/list"|cut -d' ' -f2- |MOVE_ORDER=9 "$s/wave.sh" bBlack3 58000000 21 6 0 black
sed -n '3p;4p;8p' "$d/kGraphSix/list"|cut -d' ' -f2-|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH21 148000000 22 593 1 1 3
head -8 "$d/bGraphH20/1.open"|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH22 163000000 22 593 1 1 4
cat "$d"/bGraphH18/{1,3,4}.open|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH23 164000000 22 593 1 1 4
{ cat "$d"/bGraphH20/5.open;head -1 "$d"/bGraphH18/2.open;cat "$d"/bGraphH21/2.open;cat "$d"/bGraphH18/8.open;head -4 "$d"/bGraphH18/11.open; }|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH24 186000000 22 9 1 0 4
p="$(head -1 "$d/bGraphH24/list"|cut -d' ' -f2-) d7f5 h6h5 f5h7 h5h4";build/paths moves "$start" $p|while read -r w;do if [[ $(build/paths moves "$start" $p "$w") == h4h3 ]];then build/paths moves "$start" $p "$w" h4h3|while read -r v;do if [[ $v == *g2 ]];then echo "$p $w h4h3 $v h3g2";fi;done;fi;done |"$s/distinct.sh" twentyfive|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH25 153000000 22 593 1 1 3
sed -n '9p;16p' "$d/bGraphH18/list"|cut -d' ' -f2-|"$s/advance.sh" bGraphH26 212000000 22 593 1 1 4
cat "$d"/bGraphH24/5.open|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH27 205000000 22 593 1 1 4
p="$(head -1 "$d/bGraphH25/list"|cut -d' ' -f2-) e1f1";build/paths moves "$start" $p|while read -r b;do echo "$p $b";done|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH28 137000000 22 593 1 1 3
{ sed -n '3p' "$d/bGraphH28/list";sed -n '3p' "$d/bGraphH21/list"; }|cut -d' ' -f2-|MOVE_ORDER=9 "$s/wave.sh" bBlack4 64000000 21 6 0 black
p="$(sed -n '58p' "$d/bGraphH17/list"|cut -d' ' -f2-) e6f7 f2g1 h1g1";build/paths moves "$start" $p|while read -r b;do echo "$p $b";done|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH29 204000000 22 593 1 1 4
cat "$d"/bGraphH27/{1,2,3,4}.open |"$s/distinct.sh" thirty|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH30 86000000 21 9 1 0 2
head -1 "$d/bGraphH29/list"|cut -d' ' -f2-|MOVE_ORDER=9 "$s/wave.sh" bBlack5 32000000 20 6 0 black
{ cat "$d"/bGraphH9/4.open;head -2 "$d"/bGraphH9/5.open;cat "$d"/bGraphH23/3.open;head -1 "$d"/bGraphH23/1.open; }|"$s/distinct.sh" thirtyone |WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH31 194000000 22 593 1 1 4
{ cat "$d"/bGraphH31/10.open;awk '$(NF-1)=="g1h3"{print}' "$d"/bGraphH24/2.open; }|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH32 187000000 22 593 1 1 4
head -2 "$d"/bGraphH32/5.open|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done|"$s/distinct.sh" thirtythree|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH33 181000000 22 593 1 1 3
{ cat "$d"/bGraphH32/7.open;sed -n '5p' "$d"/bGraphH33/list|cut -d' ' -f2-; } |WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH34 273000000 22 9 1 0 4
cat "$d"/bGraphH32/7.open|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH35 72000000 21 593 2 1 5
for i in "$d"/bGraphH35/{1,2,3,4,5,6}.open;do awk '{n[$(NF-1)]++;p[$(NF-1)]=$0}END{for(i in n)if(n[i]==1)print p[i]}' "$i"|sort;done|"$s/distinct.sh" thirtysix|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH36 91000000 21 593 1 1 4
awk '$(NF-1)=="c2c3"{print}' "$d/bGraphH35/1.open"|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH37 109000000 22 593 1 1 3
sed -n '2p;10p' "$d/bGraphH37/list"|cut -d' ' -f2-|WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH38 236000000 22 9 1 0 5
p='c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6';for b in e8d8 g7g6 g7g5 f7f5;do echo "$p $b";done |WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH39 280000000 22 9 1 0 5
p='c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6';for b in e8d8 g7g6;do build/paths moves "$start" $p "$b" d2c2|while read -r t;do echo "$p $b d2c2 $t";done;done |WHITE_POOL="$d/pool.white" "$s/advance.sh" bGraphH40 99000000 21 9 1 0 2
sed -n '16p' "$d/bGraphH40/list"|cut -d' ' -f2-|MOVE_ORDER=9 "$s/wave.sh" bBlack6 45000000 20 6 0 black
sed -n '27p' "$d/bGraphH40/list"|cut -d' ' -f2-|MOVE_ORDER=9 "$s/wave.sh" bBlack7 48000000 20 6 0 black
sed -n '41p' "$d/bGraphH40/list"|cut -d' ' -f2-|MOVE_ORDER=9 "$s/wave.sh" bBlack8 48000000 20 6 0 black
