#!/usr/bin/env bash
# Additional Swiss continuations after the complete second checkpoint.
set -euo pipefail
export LC_ALL=C
unset WHITE_POOL
d=build/knight
s=bench/knight
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
p='c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6'
sed -n '2p;4p' "$d/cGraph109/list"|cut -d' ' -f2-|while read -r a;do build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done;done|"$s/distinct.sh" done1|WHITE_POOL="$d/pool3" "$s/advance.sh" dGraph1 4400000 18 9 1 0 2
if [[ ${AUDIT:-0} != 1 ]];then { cat "$d/pool2.list"; for i in $(seq 1 116);do cat "$d/cGraph$i/"*.row;done; }|awk '$1~/\.dag$/'|sort -u >"$d/pool4.list";"$d/pack-white" "$start" 25 "$d/pool4" <"$d/pool4.list" 2>"$d/pool4.log";fi
awk -F, '$9>0&&substr($3,182,14)~/^(f1c1 d7b6 c1[afh]1|a2c2 d7b6 c2b2)$/{print $3}' "$d/dGraph1/csv"|WHITE_POOL="$d/pool4" "$s/advance.sh" dGraph2 136000000 22 593 1 1 4
awk -F, '$9>0&&$3~/b5a6 g7g5 (g2g3|g2g4|a6a7) /{print $3}' "$d/cGraph2/csv"|WHITE_POOL="$d/pool4" "$s/advance.sh" dGraph3 139000000 22 9 1 0 4
{ cat "$d"/dGraph3/{16,18}.open;awk '$(NF-1)=="a7a8k"||$(NF-1)=="f2f4"' "$d/dGraph3/17.open"; } |WHITE_POOL="$d/pool4" "$s/advance.sh" dGraph4 166000000 22 593 1 1 4
cat "$d"/dGraph3/{2,9}.open |WHITE_POOL="$d/pool4" "$s/advance.sh" dGraph5 121000000 22 9 1 0 3
{ cat "$d"/dGraph4/{6,7}.open;for i in 8 9;do awk '{m=$(NF-1);n[m]++;p[m]=$0}END{for(j in n)if(n[j]==1)print p[j]}' "$d/dGraph4/$i.open"|sort;done; } |"$s/distinct.sh" dsix|WHITE_POOL="$d/pool4" "$s/advance.sh" dGraph6 154000000 22 9 1 0 4
{ cat "$d/dGraph4/5.open";awk '$(NF-1)=="f2f4"' "$d/dGraph3/24.open";cat "$d/dGraph4/2.open"; } |"$s/distinct.sh" dseven|WHITE_POOL="$d/pool4" "$s/advance.sh" dGraph7 139000000 22 9 1 0 4
for f in "$d"/dGraph5/*.open;do awk '{m=$(NF-1);n[m]++;p[m]=$0}END{for(j in n)if(n[j]==1)print p[j]}' "$f"|sort;done|"$s/distinct.sh" deight|WHITE_POOL="$d/pool4" "$s/advance.sh" dGraph8 141000000 22 593 1 1 3
awk '$(NF-1)!="a2b2"' "$d/dGraph6/2.open"|WHITE_POOL="$d/pool4" "$s/advance.sh" dGraph9 181000000 22 593 1 1 3
{ cut -d' ' -f2- "$d/cGraph84/list";sed -n '9p' "$d/cGraph92/list"|cut -d' ' -f2-;sed -n '1p' "$d/cGraph78/list"|cut -d' ' -f2-;sed -n '2p;3p' "$d/cGraph80/list"|cut -d' ' -f2-; }|WHITE_POOL="$d/pool4" "$s/advance.sh" dGraph10 62000000 21 593 1 1 4
if [[ ${AUDIT:-0} != 1 ]];then "$s/bounded.sh";fi
cut -d' ' -f2- "$d/dGraph10/list"|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph11 62000000 21 593 1 1 4
{ cat "$d"/dGraph9/{1,2}.open "$d"/dGraph7/{2,6}.open;awk '$(NF-1)=="f2f4"' "$d/dGraph7/1.open";awk '$(NF-1)=="c5c6"' "$d"/dGraph9/{3,4}.open; }|"$s/distinct.sh" dtwelve|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph12 136000000 22 593 1 1 3
{ sed -n '3p' "$d/cGraph80/list";sed -n '1p;2p;3p;4p;5p' "$d/cGraph83/list"; }|cut -d' ' -f2-|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph13 189000000 22 9 1 0 4
sed -n '6p' "$d/dGraph11/list"|cut -d' ' -f2-|"$d/use-bounded.sh" dGraph14 62000000 21 593 1 1 4
sed -n '6p' "$d/dGraph11/list"|cut -d' ' -f2-|"$s/advance.sh" dGraph15 62000000 21 593 1 1 4
awk -F, '$8+$9==0{print $3}' "$d"/dGraph{1,3,4,5,6,7}/csv|MOVE_ORDER=9 "$s/wave.sh" dBlack1 14500000 20 6 0 black
h="$p g7g5 f2f4 g5f4 e2e3 f4e3 d2e3 e6e5 e3d2 e5e4 a2c2 d7c5 b4c5 f8g7 c2c3 g7c3 d2c3 h7h6 c1h6 h8h6"; { echo "$h g1e2 h6a6 c5c6 e7c6"; for b in e4e3 e7g8 e7g6 e8d7;do echo "$h g1e2 h6h2 h1h2 $b";done;for b in e7g8 e7g6 e8d7;do echo "$h a6a7 h6h2 h1h2 $b";done;cat "$d"/cGraph88/{1,2}.open; }|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph16 151000000 22 593 1 1 3
{ cat "$d"/dGraph12/{5,6}.open;awk '$(NF-1)=="c5c6"' "$d/dGraph12/7.open"; }|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph17 137000000 22 9 1 0 3
cat "$d"/dGraph16/{1,4,9,11}.open |"$s/distinct.sh" deighteen|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph18 157000000 22 9 1 0 4
{ awk '$(NF-1)!="e2g1"' "$d/dGraph16/3.open";awk '$(NF-1)=="h2h6"||$(NF-1)=="h2h4"||$(NF-1)=="h2h8"' "$d"/dGraph16/{6,7}.open; }|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph19 142000000 22 9 1 0 4
{ awk -F, '$8+$9==0{print $3}' "$d"/dGraph{12,13}/csv;sed -n '1p;6p' "$d/dGraph18/list"|cut -d' ' -f2-;head -1 "$d/dGraph19/list"|cut -d' ' -f2-; }|MOVE_ORDER=9 "$s/wave.sh" dBlack2 85000000 21 6 0 black
for f in "$d"/dGraph{18,19}/*.open;do awk '{m=$(NF-1);n[m]++;p[m]=$0}END{for(j in n)if(n[j]==1)print p[j]}' "$f"|sort;done|"$s/distinct.sh" dtwenty|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph20 118000000 22 593 1 1 3
for n in 42 44;do a=$(head -1 "$d/dGraph16/list"|cut -d' ' -f2-$((n+1)));build/paths moves "$start" $a|while read -r w;do echo "$a $w";done;done|MOVE_ORDER=9 "$s/wave.sh" dBlack3 52000000 21 6 0 black
awk -F, '$5=="unknown"{print $4}' "$d/dBlack3/data"|while read -r a;do build/paths moves "$start" $a|while read -r b;do echo "$a $b";done;done|"$s/distinct.sh" dtwentyone|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph21 94000000 21 9 1 0 3
sed -n '3p;4p' "$d/dGraph16/list"|cut -d' ' -f2-|while read -r a;do build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done;done|"$s/distinct.sh" dtwentytwo|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph22 12800000 19 593 1 1 2
{ cat "$d"/dGraph21/{106,108}.open;awk '$(NF-1)=="c5c6"' "$d/dGraph21/130.open"; }|"$s/distinct.sh" dtwentythree|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph23 129000000 22 593 1 1 4
a=$(sed -n '3p' "$d/cGraph80/list"|cut -d' ' -f2-43);build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done|"$s/distinct.sh" dtwentyfour|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph24 56500000 21 9 1 0 3
for f in "$d"/dGraph23/{1,2,3,4,5,6,7,12}.open;do awk '{m=$(NF-1);n[m]++;p[m]=p[m] $0 "\n"}END{for(j in n)if(n[j]<=2)printf "%s",p[j]}' "$f"|sort;done|"$s/distinct.sh" dtwentyfive|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph25 118000000 22 9 1 0 3
awk -F, '$8+$9==0{print $3}' "$d/dGraph24/csv"|MOVE_ORDER=9 "$s/wave.sh" dBlack4 65000000 21 6 0 black
cat "$d"/dGraph24/{19,36}.open|"$s/distinct.sh" dtwentysix|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph26 110000000 22 593 1 1 3
sed -n '1,7p' "$d/dGraph25/list"|cut -d' ' -f2-|MOVE_ORDER=593 "$s/wave.sh" dBlack5 108000000 22 6 1 black
cat "$d"/dGraph25/{2,3,4,5,6,7}.open|"$s/distinct.sh" dtwentyseven|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph27 137000000 22 593 1 1 3
{ awk -F, '$5=="unknown"{print $4}' "$d/cBlack8/data";sed -n '10p' "$d/dGraph26/list"|cut -d' ' -f2-;sed -n '2p;5p' "$d/dBlack2/list"|cut -d' ' -f2-; }|MOVE_ORDER=593 "$s/wave.sh" dBlack6 168000000 22 6 1 black
for n in 32 34;do a=$(head -1 "$d/dGraph16/list"|cut -d' ' -f2-$((n+1)));build/paths moves "$start" $a|while read -r w;do echo "$a $w";done;done|MOVE_ORDER=9 "$s/wave.sh" dBlack7 23500000 20 6 0 black
awk -F, '$5=="unknown"&&$2!=2&&$2!=12{print $4}' "$d/dBlack7/data"|while read -r a;do build/paths moves "$start" $a|while read -r b;do echo "$a $b";done;done|"$s/distinct.sh" dtwentyeight|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph28 26200000 20 9 1 0 3
cat "$d"/dGraph28/{1,4,11,17,18}.open|"$s/distinct.sh" dtwentynine|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph29 151000000 22 593 1 1 4
{ sed -n '1p;4p;11p;17p' "$d/dGraph28/list"|cut -d' ' -f2-;cat "$d"/dGraph28/{1,4,11,17}.open; }|MOVE_ORDER=9 "$s/wave.sh" dBlack8 111000000 21 6 0 black
{ cat "$d"/dGraph29/{1,2,3,4}.open;for f in "$d"/dGraph29/{5,6}.open;do awk '{m=$(NF-1);n[m]++;p[m]=$0}END{for(j in n)if(n[j]==1)print p[j]}' "$f"|sort;done; } |"$s/distinct.sh" dthirty|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph30 166000000 22 9 1 0 4
sed -n '1p;3p' "$d/dGraph30/list"|cut -d' ' -f2-|while read -r a;do build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done;done|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph31 199000000 22 593 1 1 4
cat "$d"/dGraph30/{6,7}.open "$d"/dGraph31/{2,4}.open|"$s/distinct.sh" dthirtytwo|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph32 141000000 22 9 1 0 4
awk -F, '$8+$9==0{print $3}' "$d"/dGraph31/csv|MOVE_ORDER=9 "$s/wave.sh" dBlack9 80000000 21 6 0 black
{ cut -d' ' -f2- "$d/dGraph32/list"|sed -n '1,4p;16p';cat "$d"/dGraph30/{4,5}.open; }|"$s/distinct.sh" dblackten|MOVE_ORDER=9 "$s/wave.sh" dBlack10 35000000 20 6 0 black
cat "$d"/dGraph32/16.open |MOVE_ORDER=593 "$s/wave.sh" dBlack11 129000000 22 6 1 black
{ cat "$d"/dGraph32/{1,2}.open;head -3 "$d/dGraph32/3.open";head -2 "$d/dGraph32/7.open";cat "$d/dGraph32/8.open"; }|"$s/distinct.sh" dthirtythree|WHITE_POOL="$d/pool4" "$d/use-bounded.sh" dGraph33 207000000 22 593 1 1 5
if [[ ${AUDIT:-0} != 1 ]];then { cat "$d/pool4.list"; for i in $(seq 1 32);do cat "$d/dGraph$i/"*.row;done; }|awk '$1~/\.dag$/'|sort -u >"$d/pool5.list";"$d/pack-white" "$start" 25 "$d/pool5" <"$d/pool5.list" 2>"$d/pool5.log";fi
cat "$d"/dGraph30/{4,5}.open|"$s/distinct.sh" dthirtyfour|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph34 115000000 22 593 1 1 4
{ sed -n '8p' "$d/dGraph33/list"|cut -d' ' -f2-;cat "$d"/dGraph33/7.open; } | MOVE_ORDER=9 "$s/wave.sh" dBlack12 34000000 20 6 0 black
{ awk '$(NF-1)=="h2h6" || $(NF-1)=="d3c4"' "$d"/dGraph33/{1,2,3}.open;cat "$d/dGraph33/4.open"; }|"$s/distinct.sh" dthirtyfive|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph35 156000000 22 9 1 0 4
{ awk '$(NF-1)!="a7b8k"' "$d"/dGraph33/7.open;awk '$(NF-1)=="h1f1"' "$d/dGraph33/5.open"; }|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph36 145000000 22 9 1 0 5
{ cat "$d"/dGraph36/{3,6}.open;cat "$d"/dGraph35/{2,5,7}.open;awk '$(NF-1)=="d3c4"' "$d"/dGraph35/{9,10}.open; }|"$s/distinct.sh" dthirtyseven|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph37 152000000 22 593 1 1 5
{ cat "$d"/dGraph37/{7,13,15}.open;cat "$d"/dGraph37/{3,5,6}.open;cat "$d/dGraph36/7.open"; }|"$s/distinct.sh" dthirtyeight|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph38 149000000 22 9 1 0 4
{ cut -d' ' -f2- "$d/dGraph38/list";cat "$d/dGraph37/2.open"; }|MOVE_ORDER=9 "$s/wave.sh" dBlack13 55000000 20 6 0 black
{ cat "$d"/dGraph37/{8,9,16}.open;awk '$(NF-1)=="h2h4"' "$d/dGraph37/10.open"; }|"$s/distinct.sh" dthirtynine|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph39 163000000 22 593 1 1 4
{ head -2 "$d/dGraph38/7.open";head -4 "$d/dGraph38/8.open";cat "$d"/dGraph38/{9,10,11}.open;cat "$d/dGraph37/2.open"; }|"$s/distinct.sh" dforty|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph40 134000000 22 593 1 1 4
{ cat "$d/dGraph39/1.open";awk '{print $0,"c4d5"}' "$d/dGraph35/4.open" |while read -r a;do build/paths moves "$start" $a|while read -r b;do echo "$a $b";done;done;head -2 "$d/dGraph39/7.open";cat "$d"/dGraph38/12.open; }|"$s/distinct.sh" dfortyone|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph41 185000000 22 593 1 1 5
cat "$d"/dGraph40/{6..17}.open |"$s/distinct.sh" dfortytwo|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph42 114000000 22 9 1 0 4
{ cat "$d"/dGraph41/{1,10,11}.open;awk '$(NF-1)=="d5d6" || $(NF-1)=="d5e6" || $(NF-1)=="h6f8"' "$d"/dGraph41/{4,8}.open; }|"$s/distinct.sh" dfortythree|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph43 224000000 22 9 1 0 4
{ sed -n '2,3p' "$d/dGraph43/list";sed -n '10,11p' "$d/dGraph41/list";sed -n '12p' "$d/dGraph38/list"; }|cut -d' ' -f2-|MOVE_ORDER=593 "$s/wave.sh" dBlack14 172000000 22 6 1 black
cat "$d/dGraph32/16.open" |WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph44 118000000 22 9 1 0 3
head -1 "$d/dGraph44/list"|cut -d' ' -f2- |while read -r a;do build/paths moves "$start" $a d2e3|while read -r b;do echo "$a d2e3 $b";done;done|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph45 200000000 22 593 1 1 6
{ cat "$d/dGraph43/1.open";head -2 "$d/dGraph43/4.open";head -1 "$d/dGraph43/5.open";head -4 "$d/dGraph43/6.open";head -1 "$d/dGraph43/8.open"; }|"$s/distinct.sh" dfortysix|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph46 115000000 22 593 1 1 4
{ cat "$d"/dGraph45/{2,3}.open;head -2 "$d/dGraph45/1.open"; }|"$s/distinct.sh" dfortyseven|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph47 96000000 21 9 1 0 4
{ for i in 10 11;do a=$(sed -n "${i}p" "$d/dGraph41/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r b;do if [[ $b != ?2?4 ]];then echo "$a $b";fi;done;done;a=$(sed -n '12p' "$d/dGraph38/list"|cut -d' ' -f2-);for w in a6a7 g2g3 h2h3;do echo "$a $w";done; }|MOVE_ORDER=9 "$s/wave.sh" dBlack15 164000000 22 6 0 black
{ head -1 "$d/dGraph46/1.open";head -3 "$d/dGraph46/2.open";head -2 "$d/dGraph46/4.open"; }|"$s/distinct.sh" dfortyeight|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph48 138000000 22 9 1 0 4
cat "$d"/dGraph43/{2,3}.open |awk '$NF=="f7f8"'|while read -r a;do build/paths moves "$start" $a|while read -r b;do echo "$a $b";done;done|MOVE_ORDER=593 "$s/wave.sh" dBlack16 108000000 22 6 1 black
cat "$d"/dGraph43/{2,3}.open |awk '$NF=="f7e8"'|while read -r a;do build/paths moves "$start" $a|while read -r b;do echo "$a $b";done;done|MOVE_ORDER=9 "$s/wave.sh" dBlack17 146000000 22 6 0 black
{ cat "$d"/dGraph47/{2,3,7,8}.open;head -3 "$d/dGraph47/10.open";head -2 "$d/dGraph47/11.open"; }|"$s/distinct.sh" dfortynine|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph49 146000000 22 9 1 0 5
{ awk '$(NF-1)=="g1f3"' "$d"/dGraph45/{1,4,5}.open;sed -n '2,3p' "$d/dGraph45/list"|cut -d' ' -f2- |while read -r a;do build/paths moves "$start" $a g1f3 |while read -r b;do echo "$a g1f3 $b";done;done; }|"$s/distinct.sh" dfifty|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph50 131000000 22 117 1 1 5
awk -F, '$8+$9==0{print $3}' "$d/dGraph50/7.csv"|MOVE_ORDER=9 "$s/wave.sh" dBlack18 74000000 20 6 0 black
a=$(sed -n '2p' "$d/dGraph45/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do echo "$a $w";done|MOVE_ORDER=9 "$s/wave.sh" dBlack19 18000000 20 6 0 black
a=$(sed -n '2p' "$d/dGraph47/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do echo "$a $w";done|MOVE_ORDER=9 "$s/wave.sh" dBlack20 24000000 20 6 0 black
cat "$d"/dGraph49/{3,4}.open|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph51 147000000 22 593 1 1 5
a=$(sed -n '2p' "$d/dGraph31/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do echo "$a $w";done|MOVE_ORDER=9 "$s/wave.sh" dBlack21 32000000 20 6 0 black
awk -F, '$5=="unknown"&&($2==4||$2==6||$2>=14){print $4}' "$d/dBlack21/data"|while read -r a;do build/paths moves "$start" $a|while read -r b;do echo "$a $b";done;done|"$s/distinct.sh" dfiftytwo|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph52 23500000 20 9 1 0 3
awk '$(NF-1)=="a7b8k"' "$d/dGraph33/7.open"|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph53 146000000 22 593 1 1 4
awk -F, '$9>0&&($2<=18||($2>54&&$2<=90)){print $3}' "$d/dGraph52/csv"|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph54 118000000 22 593 1 1 4
{ head -3 "$d/dGraph54/13.open";cat "$d/dGraph54/15.open"; }|"$s/distinct.sh" dfiftyfive|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph55 148000000 22 9 1 0 5
{ awk -F, '$8+$9==0{print $3}' "$d"/dGraph55/{3,4}.csv;sed -n '15p' "$d/dGraph54/list"|cut -d' ' -f2-|while read -r a;do build/paths moves "$start" $a|while read -r w;do echo "$a $w";done;done; }|MOVE_ORDER=9 "$s/wave.sh" dBlack22 26800000 20 6 0 black
sed -n '5,6p;10p' "$d/dGraph55/list"|cut -d' ' -f2-|while read -r a;do build/paths moves "$start" $a|while read -r w;do echo "$a $w";done;done|MOVE_ORDER=9 "$s/wave.sh" dBlack23 18800000 20 6 0 black
kd="$p g7g5 f2f4 g5f4 e2e3 f4e3 d2e3 e6e5 e3d2"
{
  for b in g6f4 g6f8;do echo "$kd f8g7 g1e2 e7g6 a2a1 d7c5 b4c5 f7f6 a6a7 $b";done
  for b in d7f8 d7c5 h7h6;do echo "$kd f8g7 g1e2 f7f6 a2b2 $b";done
  echo "$kd f8g7 g1e2 g7h6 e2d4 h6d2"
  for b in e5e4 d7f6 d7c5 e7g8 e7c6 d8e8 d8c8 d8c7 f8g7;do echo "$kd e8d8 f1d3 $b";done
}|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph56 173000000 22 593 1 1 4
if [[ ${AUDIT:-0} != 1 ]];then { cat "$d/pool5.list"; for i in $(seq 33 55);do cat "$d/dGraph$i/"*.row;done; }|awk '$1~/\.dag$/'|sort -u >"$d/pool6.list";"$d/pack-white" "$start" 25 "$d/pool6" <"$d/pool6.list" 2>"$d/pool6.log";fi
sed -n '7p' "$d/dGraph56/list"|cut -d' ' -f2- |while read -r a;do build/paths moves "$start" $a d3e4|while read -r b;do echo "$a d3e4 $b";done;done|WHITE_POOL="$d/pool5" "$d/use-bounded.sh" dGraph57 120000000 22 9 1 0 4
sed -n '1p;6p' "$d/dGraph56/list"|cut -d' ' -f2-|while read -r a;do build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done;done|WHITE_POOL="$d/pool6" "$d/use-bounded.sh" dGraph58 112000000 22 9 1 0 4
head -2 "$d/dGraph58/list"|cut -d' ' -f2-|while read -r a;do build/paths moves "$start" $a|while read -r w;do echo "$a $w";done;done|MOVE_ORDER=9 "$s/wave.sh" dBlack24 22100000 21 6 0 black
{ awk '$(NF-1)=="e2d4"||$(NF-1)=="e2f4"||$(NF-1)=="d2c2"' "$d"/dGraph56/{3,5}.open;cat "$d/dGraph57/20.open"; }|"$s/distinct.sh" dfiftynine|WHITE_POOL="$d/pool6" "$d/use-bounded.sh" dGraph59 175000000 22 9 1 0 4
sed -n '43p' "$d/dBlack24/list"|cut -d' ' -f2-|while read -r a;do build/paths moves "$start" $a|while read -r b;do echo "$a $b";done;done|WHITE_POOL="$d/pool6" "$d/use-bounded.sh" dGraph60 95000000 22 9 1 0 4
cat "$d"/dGraph57/{16..18}.open|WHITE_POOL="$d/pool6" "$d/use-bounded.sh" dGraph61 180000000 22 593 1 1 4
head -1 "$d/dGraph60/list"|cut -d' ' -f2-|while read -r a;do build/paths moves "$start" $a|while read -r w;do echo "$a $w";done;done|MOVE_ORDER=9 "$s/wave.sh" dBlack25 25800000 20 6 0 black
awk -F, '$5=="unknown"{print $4}' "$d/dBlack25/data"|while read -r a;do build/paths moves "$start" $a|while read -r b;do echo "$a $b";done;done|WHITE_POOL="$d/pool6" "$d/use-bounded.sh" dGraph62 155000000 22 593 1 1 4
cat "$d/dGraph59/7.open" "$d"/dGraph61/{1,2,3}.open|"$s/distinct.sh" dsixtythree|WHITE_POOL="$d/pool6" "$d/use-bounded.sh" dGraph63 112000000 22 9 1 0 4
{ awk '$(NF-1)=="d2e3" || $(NF-1)=="g2g3" || $(NF-1)=="g2g4"' "$d"/dGraph59/{1,2,5,6}.open;cat "$d/dGraph59/3.open"; }|"$s/distinct.sh" dsixtyfour|WHITE_POOL="$d/pool6" "$d/use-bounded.sh" dGraph64 123000000 22 593 1 1 3
{ sed -n '3p' "$d/dGraph58/list";sed -n '20,21p' "$d/dGraph62/list"; }|cut -d' ' -f2-|MOVE_ORDER=9 "$s/wave.sh" dBlack26 61000000 21 6 0 black
