#!/usr/bin/env bash
# Next round after 11...Rg8.
set -euo pipefail
export LC_ALL=C
d=build/knight
s=bench/knight
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
p='c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 e1d2 g8e7 c2c7 b8d7 c7a7 a8a7 b2b4 a7a2 a1a2 c8a6 b5a6'
{ build/paths moves "$start" $p g7g5 h2h4 g5h4 h1h4|while read -r b;do echo "$p g7g5 h2h4 g5h4 h1h4 $b";done;sed -n '108p;110p' "$d/kGraphFive/list"|cut -d' ' -f2-; }|WHITE_POOL="$d/pool.white" "$s/advance.sh" cGraph1 96000000 21 9 1 0 3
for b in g7g5 g7g6 e8d8;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done|MOVE_ORDER=9 "$s/wave.sh" cBlack1 11300000 19 6 0 black
awk -F, '$5=="unknown"{print $4}' "$d/cBlack1/data"|while read -r a;do build/paths moves "$start" $a|while read -r b;do echo "$a $b";done;done |WHITE_POOL="$d/pool.white" "$s/advance.sh" cGraph2 4600000 18 9 1 0 2
if [[ ${AUDIT:-0} != 1 ]];then "$s/refresh.sh";fi
awk '$(NF-1)=="c1a3"' "$d/bGraphH24/3.open"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph3 186000000 22 9 1 0 4
awk -F, '$9>0&&$3~"g7g6 (a2c2|b4b5) "{print $3}' "$d/cGraph2/csv"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph4 196000000 22 9 1 0 4
awk -F, '$9>0&&$3~"e8d8 (e2e4|b4b5) "{print $3}' "$d/cGraph2/csv"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph5 193000000 22 593 1 1 4
awk -F, '$9>0&&$3~"g7g5 e2e4 "{print $3}' "$d/cGraph2/csv"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph6 75000000 21 593 1 1 4
cat "$d/cGraph6/open"|"$s/distinct.sh" cseven|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph7 129000000 22 9 1 0 3
{ head -2 "$d"/cGraph3/2.open;cat "$d"/cGraph3/4.open; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph8 134000000 22 593 1 1 4
cat "$d"/cGraph7/{1,2,3,4}.open|"$s/distinct.sh" cnine|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph9 201000000 22 593 1 1 4
cat "$d"/cGraph4/{1,2,3}.open|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph10 117000000 22 593 1 1 3
{ cat "$d/cGraph5/1.open";awk '$(NF-1)!="d2e3"' "$d/cGraph5/3.open";cat "$d"/cGraph5/{4,5,7}.open; } |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph11 111000000 21 9 1 0 3
sed -n '3,4p' "$d/bGraphH3/list"|cut -d' ' -f2-|while read -r a;do build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done;done |"$s/distinct.sh" ctwelve|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph12 128000000 22 593 1 1 3
cat "$d"/cGraph10/3.open "$d"/cGraph7/{7,8,9,10}.open "$d"/cGraph9/{1,2}.open|"$s/distinct.sh" cthirteen|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph13 128000000 22 9 1 0 3
awk -F, '$8+$9==0{print $3}' "$d"/cGraph{1,2,3,4,5,6,7,8,9}/csv|MOVE_ORDER=9 "$s/wave.sh" cBlack2 32000000 20 6 0 black
{ cat "$d/cGraph9/3.open";head -1 "$d/cGraph10/4.open";cat "$d"/cGraph10/5.open; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph14 159000000 22 593 1 1 4
cat "$d"/cGraph10/{7,8}.open|while read -r a;do build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done;done|"$s/distinct.sh" cfifteen |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph15 54000000 21 593 1 1 2
cat "$d"/cGraph13/{1,2}.open "$d"/cGraph14/{1,2}.open |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph16 189000000 22 9 1 0 4
awk -F, '$8+$9==0{print $3}' "$d"/cGraph{10,11,12,13,14,15}/csv|MOVE_ORDER=9 "$s/wave.sh" cBlack3 21000000 20 6 0 black
{ cat "$d"/cGraph11/3.open;for i in {1..9};do awk '{m=$(NF-1);n[m]++;p[m]=$0}END{for(j in n)if(n[j]==1)print p[j]}' "$d/cGraph12/$i.open"|sort;done; } |"$s/distinct.sh" cseventeen|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph17 128000000 22 9 1 0 3
awk -F, '$9&&$3~"(e8d8|g7g5|g7g6) g2g3 "{print $3}' "$d/cGraph2/csv"|"$s/distinct.sh" ceighteen|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph18 103000000 22 593 1 1 4
{ cat "$d"/cGraph11/{9,15}.open;cat "$d"/cGraph15/9.open; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph19 167000000 22 593 1 1 4
{ head -2 "$d/cGraph17/1.open";cat "$d"/cGraph13/{8,9,10}.open; }|"$s/distinct.sh" ctwenty|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph20 176000000 22 593 1 1 4
cat "$d/cGraph1/21.open" |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph21 176000000 22 593 1 1 5
cat "$d/cGraph20/1.open"|while read -r a;do build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done;done|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph22 121000000 22 9 1 0 3
a=$(sed -n '12p' "$d/cGraph22/list"|cut -d' ' -f2-);build/paths moves "$start" $a h6f8|while read -r b;do echo "$a h6f8 $b";done|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph23 153000000 22 593 1 1 3
{ cat "$d/cGraph21/2.open";awk '$(NF-1)=="g1f3"||$(NF-1)=="h2h4"' "$d/cGraph21/4.open";awk '$(NF-1)=="a6a7"' "$d/cGraph21/6.open"; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph24 141000000 22 9 1 0 3
awk '$(NF-1)=="e3d4"||$(NF-1)=="e3d2"' "$d/cGraph21/1.open"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph25 191000000 22 9 1 0 4
awk '$(NF-1)=="e3d4"||$(NF-1)=="c1b2"||$(NF-1)=="a2a1"' "$d/cGraph21/7.open"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph26 171000000 22 9 1 0 4
awk '$(NF-1)=="e3f2"' "$d/cGraph21/1.open"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph27 104000000 22 9 1 0 3
{ head -1 "$d/cGraph24/4.open";cat "$d"/cGraph24/{5,6}.open;awk '$(NF-1)=="a7b8n"' "$d/cGraph24/13.open"; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph28 197000000 22 593 1 1 4
{ cat "$d/cGraph24/1.open";awk '$(NF-1)=="h2h4"' "$d/cGraph24/16.open"; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph29 169000000 22 9 1 0 4
cat "$d"/cGraph27/{1,6}.open|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph30 143000000 22 593 1 1 4
cat "$d"/cGraph26/3.open "$d"/cGraph28/6.open|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph31 162000000 22 9 1 0 4
cat "$d"/cGraph26/1.open "$d"/cGraph28/{2,3}.open "$d"/cGraph25/3.open|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph32 145000000 22 593 1 1 3
cat "$d"/cGraph25/1.open |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph33 192000000 22 593 1 1 4
a=$(cat "$d/cGraph31/3.open");build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph34 108000000 21 9 1 0 3
{ cat "$d"/cGraph{29/1,31/2}.open;awk '$(NF-1)=="c5c6"||$(NF-1)=="a6a7"||$(NF-1)=="g1e2"' "$d"/cGraph32/{10,11}.open; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph35 149000000 22 593 1 1 3
cat "$d"/cGraph32/{1,8}.open "$d"/cGraph29/3.open|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph36 165000000 22 9 1 0 4
{ cat "$d"/cGraph34/23.open;head -2 "$d/cGraph33/1.open";head -1 "$d/cGraph31/1.open"; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph37 177000000 22 593 1 1 4
cat "$d"/cGraph34/25.open "$d"/cGraph35/{1,5,8,9}.open |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph38 154000000 22 9 1 0 4
awk -F, '$8+$9==0{print $3}' "$d"/cGraph{16..35}/csv|MOVE_ORDER=9 "$s/wave.sh" cBlack4 37000000 20 6 0 black
{ head -5 "$d/cGraph37/3.open";cat "$d/cGraph37/5.open"; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph39 151000000 22 9 1 0 3
cat "$d/cGraph27/7.open" "$d/cGraph30/2.open"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph40 85000000 21 593 1 1 3
cat "$d"/cGraph{38/1,36/6}.open|while read -r a;do build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done;done |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph41 186000000 22 593 1 1 5
a=$(head -1 "$d/cGraph41/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done |"$s/distinct.sh" cfortytwo|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph42 81000000 21 9 1 0 4
cat "$d"/cGraph38/{2,3}.open|"$s/distinct.sh" cfortythree|while read -r a;do build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done;done |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph43 143000000 22 593 1 1 3
a=$(sed -n '8p' "$d/cGraph42/list"|cut -d' ' -f2-);for w in a2a4 a2a5 a2a6 a2a7 a2a8;do echo "$a $w c4c3 c1b2 c3b2";done|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph44 132000000 22 593 1 1 4
cat "$d"/cGraph42/{34,36,38,40}.open|"$s/distinct.sh" cfortyfive|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph45 117000000 22 593 1 1 4
{ awk '$(NF-1)=="a2c2"' "$d/cGraph25/2.open";awk '$(NF-1)=="g1h3"' "$d/cGraph32/10.open";awk '$(NF-1)=="g1e2"' "$d/cGraph25/6.open";awk '$(NF-1)=="g1h3"' "$d/cGraph25/7.open"; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph46 124000000 22 9 1 0 3
awk '$(NF-1)=="g1e2"' "$d/cGraph31/1.open" |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph47 123000000 22 9 1 0 3
cat "$d/cGraph43/2.open"|while read -r a;do build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done;done|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph48 164000000 22 593 1 1 4
cat "$d/cGraph48/list"|head -2|cut -d' ' -f2-|while read -r a;do build/paths moves "$start" $a|while read -r w;do b=$(build/paths moves "$start" $a "$w");if [[ $b && $b != *$'\n'* ]];then echo "$a $w $b";fi;done;done |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph49 131000000 22 9 1 0 4
a=$(head -1 "$d/cGraph48/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph50 6400000 19 593 1 1 1
{ grep 'b4b5' "$d/cGraph48/1.open";cat "$d"/cGraph46/{3,7}.open; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph51 171000000 22 9 1 0 4
a=$(grep 'b4b5' "$d/cGraph48/1.open");build/paths moves "$start" $a |while read -r w;do b=$(build/paths moves "$start" $a "$w");if [[ $b && $b != *$'\n'* ]];then echo "$a $w $b";fi;done |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph52 157000000 22 593 1 1 3
{ awk '$(NF-1)=="b4c5"' "$d"/cGraph46/1.open;cat "$d"/cGraph46/{9,10,11}.open; }|"$s/distinct.sh" cfiftythree|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph53 141000000 22 593 1 1 3
a=$(head -1 "$d/cGraph52/list"|cut -d' ' -f2-);for w in b5b6 a6a7;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph54 92000000 21 9 1 0 3
cat "$d"/cGraph47/{5,1,2,4}.open |"$s/distinct.sh" cfiftyfive|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph55 73000000 21 593 1 1 2
awk '$(NF-1)=="g1e2"' "$d/cGraph33/1.open"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph56 175000000 22 9 1 0 3
cat "$d"/cGraph{36/1,35/2,32/2,32/4}.open|"$s/distinct.sh" cfiftyseven|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph57 25100000 20 593 1 1 3
awk '$(NF-1)=="g1h3"' "$d/cGraph33/1.open"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph58 97000000 21 593 1 1 4
{ cat "$d/cGraph53/2.open";awk '$(NF-1)=="h2h4"' "$d/cGraph25/6.open";awk '$(NF-1)=="g1e2"' "$d/cGraph25/7.open"; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph59 125000000 22 9 1 0 4
awk -F, '$8+$9==0{print $3}' "$d"/cGraph{36..55}/csv "$d/cGraph56/11.csv" |MOVE_ORDER=9 "$s/wave.sh" cBlack5 29000000 20 6 0 black
{ awk '$(NF-1)!="h3g1"' "$d"/cGraph58/{2,3}.open;cat "$d/cGraph58/1.open"; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph60 137000000 22 9 1 0 4
{ cat "$d"/cGraph58/{4,12}.open;awk '$(NF-1)=="a2d2"' "$d"/cGraph58/11.open; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph61 156000000 22 9 1 0 3
{ cat "$d"/cGraph59/{1,3}.open;awk '$(NF-1)=="g1e2"||$(NF-1)=="g1f3"||$(NF-1)=="g2g3"' "$d"/cGraph59/{4,7,8}.open;for i in 11 12 14;do awk '{m=$(NF-1);n[m]++;p[m]=$0}END{for(j in n)if(n[j]==1)print p[j]}' "$d/cGraph59/$i.open"|sort;done; }|"$s/distinct.sh" csixtytwo|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph62 96000000 21 9 1 0 3
{ sed -n '1p;7p' "$d/cGraph21/list"|cut -d' ' -f2-;sed -n '2p' "$d/cGraph59/list"|cut -d' ' -f2-;awk -F, '$8+$9==0{print $3}' "$d"/cGraph60/9.csv "$d"/cGraph61/{5,6,8}.csv; } |MOVE_ORDER=9 "$s/wave.sh" cBlack6 93000000 21 6 0 black
cat "$d"/cGraph62/{1,2,3}.open|"$s/distinct.sh" csixtythree|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph63 152000000 22 593 1 1 3
{ cat "$d"/cGraph62/{4,6,8}.open;awk '$(NF-1)!="g1h3"' "$d/cGraph62/7.open";cat "$d"/cGraph62/17.open;awk '$(NF-1)=="d2c3"' "$d/cGraph62/18.open"; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph64 169000000 22 593 1 1 4
{ cat "$d"/cGraph63/{1,5}.open;cat "$d"/cGraph62/{21,22}.open;awk '$(NF-1)=="d2c3"||$(NF-1)=="d2e3"' "$d"/cGraph62/{19,20}.open; } |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph65 176000000 22 593 1 1 4
{ awk '$(NF-1)=="e2d4"||$(NF-1)=="g2g4"' "$d/cGraph64/10.open";cat "$d/cGraph64/11.open";cat "$d/cGraph62/13.open";head -1 "$d/cGraph62/20.open"; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph66 121000000 22 593 1 1 4
awk '$(NF-1)=="a6a7"||$(NF-1)=="c5c6"' "$d/cGraph64/1.open"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph67 161000000 22 9 1 0 3
a=$(sed -n '2p' "$d/cGraph67/list"|cut -d' ' -f2-);build/paths moves "$start" $a h1h2|while read -r b;do echo "$a h1h2 $b";done|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph68 110000000 21 593 1 1 3
a=$(head -1 "$d/cGraph65/1.open");build/paths moves "$start" $a h1h2|while read -r b;do echo "$a h1h2 $b";done|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph69 135000000 22 593 1 1 3
cat "$d"/cGraph66/{4,5,6}.open "$d"/cGraph65/6.open|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph70 131000000 22 9 1 0 3
{ sed -n '2p;3p;12p' "$d/cGraph68/list";head -1 "$d/cGraph69/list"; }|cut -d' ' -f2-|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph71 142000000 22 9 1 0 4
for i in 2 3 12;do awk '{m=$(NF-1);n[m]++;p[m]=$0}END{for(j in n)if(n[j]==1)print p[j]}' "$d/cGraph68/$i.open"|sort;done|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph72 141000000 22 9 1 0 4
a=$(sed -n '7p' "$d/cGraph21/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph73 5100000 18 9 1 0 2
cat "$d"/cGraph69/1.open "$d"/cGraph67/1.open|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph74 179000000 22 9 1 0 4
awk -F, '$9>0&&substr($3,141,4)=="g1e2"{print $3}' "$d"/cGraph73/*.csv|sort |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph75 218000000 22 9 1 0 4
awk -F, '$8+$9==0{print $3}' "$d/cGraph73/csv"|MOVE_ORDER=9 "$s/wave.sh" cBlack7 19000000 20 6 0 black
cut -d' ' -f2- "$d/cGraph75/list"|while read -r a;do build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done;done|"$s/distinct.sh" cseventysix|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph76 51000000 21 593 1 1 2
awk '$(NF-1)=="g1f3"||$(NF-1)=="g2g4"||$(NF-1)=="c3d4"' "$d/cGraph74/1.open"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph77 151000000 22 593 1 1 4
{ head -1 "$d/cGraph74/5.open";cat "$d/cGraph74/6.open"; } |WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph78 208000000 22 593 1 1 4
cat "$d"/cGraph76/{13,14,15,16}.open|"$s/distinct.sh" cseventynine|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph79 119000000 22 593 1 1 3
{ awk '$(NF-1)=="d4e4"||$(NF-1)=="g2g4"' "$d/cGraph78/1.open";cat "$d"/cGraph78/4.open "$d"/cGraph74/7.open; }|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph80 158000000 22 9 1 0 4
for i in "$d"/cGraph80/{1,2,3}.open "$d"/cGraph79/{1,2,5,6,9}.open;do awk '{m=$(NF-1);n[m]++;p[m]=p[m] $0 "\n"}END{for(j in n)if(n[j]<=2)printf "%s",p[j]}' "$i"|sort;done|"$s/distinct.sh" ceightyone|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph81 168000000 22 593 1 1 4
awk -F, '$9==1{print $3}' "$d/cGraph76/csv"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph82 146000000 22 9 1 0 3
a=$(sed -n '3p' "$d/cGraph80/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do echo "$a $w";done|MOVE_ORDER=9 "$s/wave.sh" cBlack8 57000000 21 6 0 black
awk -F, '$5=="unknown"{print $4}' "$d/cBlack8/data"|while read -r a;do build/paths moves "$start" $a|while read -r b;do echo "$a $b";done;done|"$s/distinct.sh" ceightythree|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph83 104000000 22 593 1 1 3
cat "$d/cGraph81/2.open"|while read -r a;do build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done;done|"$s/distinct.sh" ceightyfour|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph84 240000000 22 9 1 0 3
awk -F, '$9>0&&$3~/b5a6 g7g5 e2e3 /{print $3}' "$d/cGraph2/csv"|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph85 141000000 22 9 1 0 4
if [[ ${AUDIT:-0} != 1 ]];then { cat "$d/pool2.list"; for i in $(seq 1 81);do cat "$d/cGraph$i/"*.row;done; }|awk '$1~/\.dag$/'|sort -u >"$d/pool3.list";"$d/pack-white" "$start" 25 "$d/pool3" <"$d/pool3.list" 2>"$d/pool3.log";fi
a=$(sed -n '3p' "$d/cGraph80/list"|cut -d' ' -f2-41);build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done|"$s/distinct.sh" ceightysix|WHITE_POOL="$d/pool2" "$s/advance.sh" cGraph86 32000000 20 9 1 0 3
cut -d' ' -f2- "$d/cGraph75/list"|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph87 218000000 22 9 1 0 4
awk -F, '$8+$9==0{print $3}' "$d/cGraph86/csv"|MOVE_ORDER=9 "$s/wave.sh" cBlack9 36000000 20 6 0 black
awk -F, 'substr($3,201,4)~/^(f1c4|g2g4|g1e2|a6a7)$/{print $3}' "$d/cGraph86/csv"|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph88 155000000 22 593 1 1 3
for f in "$d"/cGraph85/*.open;do awk '{m=$(NF-1);n[m]++;p[m]=p[m] $0 "\n"}END{for(j in n)if(n[j]<=2)printf "%s",p[j]}' "$f"|sort;done|"$s/distinct.sh" ceightynine|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph89 125000000 22 593 1 1 4
a=$(sed -n '4p' "$d/cGraph84/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph90 31000000 20 593 1 1 3
a=$(sed -n '4p' "$d/cGraph84/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do echo "$a $w";done|MOVE_ORDER=9 "$s/wave.sh" cBlack10 77000000 21 6 0 black
cat "$d"/cGraph88/{1,2}.open "$d"/cGraph89/{2,3,4,9,11,13}.open|"$s/distinct.sh" cninetyone|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph91 146000000 22 9 1 0 3
for i in 1 2;do a=$(sed -n "${i}p" "$d/cGraph80/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do echo "$a $w";done;done|MOVE_ORDER=9 "$s/wave.sh" cBlack11 52000000 21 6 0 black
awk '$(NF-1)=="h3g1"' "$d/cGraph80/1.open"|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph92 125000000 22 593 1 1 3
cat "$d"/cGraph91/{1,2,3,6,8,11}.open|"$s/distinct.sh" cninetythree|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph93 130000000 22 593 1 1 3
awk -F, '$2>=32&&$5=="unknown"{print $4}' "$d/cBlack11/data"|while read -r a;do build/paths moves "$start" $a|while read -r b;do echo "$a $b";done;done|"$s/distinct.sh" cninetyfour|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph94 68000000 21 9 1 0 3
cat "$d"/cGraph93/{12,18}.open "$d"/cGraph91/{7,10}.open|"$s/distinct.sh" cninetyfive|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph95 169000000 22 9 1 0 4
a=$(sed -n '1p' "$d/cGraph78/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do echo "$a $w";done|MOVE_ORDER=9 "$s/wave.sh" cBlack12 54000000 21 6 0 black
a="$p g7g5 e2e4 e7f5 e4f5 f8b4 f5e6 b4d2 e6d7 e8d7";build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph96 112000000 22 9 1 0 4
{ cat "$d"/cGraph95/{1,2,3}.open;for x in e5e4 e8d8 e8f7;do echo "$p g7g5 e2e4 f7f6 e4e5 f6e5 g1e2 $x";done;echo "$p g7g5 e2e4 d7c5 b4c5 e7f5 e4f5 f8c5 f5e6 c5f2 e6f7 e8f7"; }|"$s/distinct.sh" cninetyseven|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph97 174000000 22 593 1 1 3
a="$p g7g5 e2e4 e7f5 e4f5 f8b4 f5e6 b4d2";build/paths moves "$start" $a|while read -r w;do echo "$a $w";done|MOVE_ORDER=9 "$s/wave.sh" cBlack13 65000000 21 6 0 black
awk -F, '$9>0&&substr($3,261,4)=="g2g4"{print $3}' "$d/cGraph94/csv"|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph98 215000000 22 593 1 1 4
cat "$d/cGraph16/3.open"|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph99 122000000 22 9 1 0 3
cat "$d"/cGraph97/{1,2,3,9}.open|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph100 147000000 22 9 1 0 3
cat "$d/cGraph97/6.open"|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph101 153000000 22 9 1 0 4
for f in "$d"/cGraph98/*.open;do awk '{m=$(NF-1);n[m]++;p[m]=$0}END{for(j in n)if(n[j]==1)print p[j]}' "$f"|sort;done|"$s/distinct.sh" chundredtwo|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph102 139000000 22 9 1 0 3
for f in "$d"/cGraph99/*.open;do awk '{m=$(NF-1);n[m]++;p[m]=$0}END{for(j in n)if(n[j]==1)print p[j]}' "$f"|sort;done|"$s/distinct.sh" chundredthree|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph103 114000000 22 593 1 1 3
{ cat "$d"/cGraph100/{2,3,4,6}.open "$d/cGraph101/1.open";awk '$(NF-1)=="d2e3"||$(NF-1)=="f2f3"' "$d/cGraph101/2.open"; } |"$s/distinct.sh" chundredfour|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph104 144000000 22 593 1 1 3
for f in "$d"/cGraph102/{2,3,4}.open;do awk '{m=$(NF-1);n[m]++;p[m]=$0}END{for(j in n)if(n[j]==1)print p[j]}' "$f"|sort;done|"$s/distinct.sh" chundredfive|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph105 185000000 22 593 1 1 4
a=$(sed -n '7p' "$d/cGraph104/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do build/paths moves "$start" $a "$w"|while read -r b;do echo "$a $w $b";done;done|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph106 26000000 20 9 1 0 2
{ cat "$d"/cGraph104/{2,4,6}.open "$d/cGraph103/10.open";awk '$(NF-1)=="h2h4"' "$d/cGraph104/5.open";cat "$d"/cGraph106/{39,40,41,42,43}.open; }|"$s/distinct.sh" chundredseven|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph107 163000000 22 593 1 1 3
{ awk -F, '$8+$9==0{print $3}' "$d"/cGraph{100,106}/csv;sed -n '2p;6p' "$d/cGraph105/list"|cut -d' ' -f2-; }|MOVE_ORDER=9 "$s/wave.sh" cBlack14 42000000 21 6 0 black
a=$(sed -n '6p' "$d/cGraph107/list"|cut -d' ' -f2-);build/paths moves "$start" $a|while read -r w;do echo "$a $w";done|MOVE_ORDER=9 "$s/wave.sh" cBlack15 21000000 20 6 0 black
sed -n '11p' "$d/cBlack14/list"|cut -d' ' -f2-|MOVE_ORDER=593 "$s/wave.sh" cBlack16 113000000 22 6 1 black
awk -F, '$5=="unknown"{print $4}' "$d/cBlack15/data"|while read -r a;do build/paths moves "$start" $a|while read -r b;do echo "$a $b";done;done|"$s/distinct.sh" chundredeight|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph108 7800000 19 9 1 0 2
{ awk -F, '$9>0&&substr($3,182,4)~/^(f1c1|a2c2|a6a7|a2a3)$/{print $3}' "$d/cGraph108/csv";cat "$d"/cGraph107/{1,2,3,4,5}.open; }|"$s/distinct.sh" chundrednine|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph109 126000000 22 593 1 1 3
cat "$d/cGraph108/37.open"|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph110 189000000 22 9 1 0 4
cat "$d"/cGraph108/{101,243}.open "$d"/cGraph109/{8,9}.open |"$s/distinct.sh" chundredeleven|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph111 151000000 22 9 1 0 4
{ cat "$d/cGraph106/44.open";tail -1 "$d/cGraph109/2.open";tail -3 "$d/cGraph109/4.open"; }|"$s/distinct.sh" chundredtwelve|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph112 151000000 22 9 1 0 3
{ cat "$d/cGraph110/2.open";awk '$(NF-1)=="f1d1"||$(NF-1)=="f2f4"' "$d/cGraph111/6.open"; }|"$s/distinct.sh" chundredthirteen|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph113 135000000 22 593 1 1 4
{ awk '$(NF-1)=="a6a7"||$(NF-1)=="b4b5"' "$d/cGraph111/1.open";awk '$(NF-1)=="f2f4"' "$d/cGraph110/1.open";cat "$d"/cGraph111/{4,5}.open "$d/cGraph113/6.open"; } |"$s/distinct.sh" chundredfourteen|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph114 97000000 21 9 1 0 3
cat "$d"/cGraph112/{4,6,7}.open "$d/cGraph113/5.open"|"$s/distinct.sh" chundredfifteen|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph115 112000000 21 593 1 1 3
for f in "$d"/cGraph114/{1,2,5,7,10,11}.open "$d"/cGraph115/{2,4,5,6,9}.open;do awk '{m=$(NF-1);n[m]++;p[m]=$0}END{for(j in n)if(n[j]==1)print p[j]}' "$f"|sort;done|"$s/distinct.sh" chundredsixteen|WHITE_POOL="$d/pool3" "$s/advance.sh" cGraph116 128000000 22 593 1 1 4
awk -F, '$8+$9==0{print $3}' "$d"/cGraph{114,115,116}/csv|MOVE_ORDER=593 "$s/wave.sh" cBlack17 96000000 22 6 1 black
