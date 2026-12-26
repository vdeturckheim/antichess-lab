#!/usr/bin/env bash
set -euo pipefail
s=bench/openhunt
d=build/hunt
mkdir -p "$d"
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
for b in c8a6 b8a6 e7e6 d7d6;do build/paths moves "$start" c2c4 b7b5 c4b5 "$b" |while read -r w;do echo "c2c4 b7b5 c4b5 $b $w";done;done |"$s/wave.sh" four 123000000 21 6 0 black
for m in c8a6 b8a6 d7d6 e7e6;do echo "c2c4 b7b5 c4b5 $m";done |MOVE_ORDER=9 "$s/wave.sh" direct 262000000 22 6 0 white
cut -d' ' -f2- "$d/four/list" |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" resist 17200000 19 8 2 white
awk -F, '$5=="unknown"&&$4~/ (d7d6|e7e6) /{print $4}' "$d/four/data" |while read -r p;do build/paths moves "$start" $p|while read -r b;do echo "$p $b";done;done >"$d/answers"
DEPTH=19 MOVE_ORDER=0 "$s/wave.sh" attacks 7550000 18 8 2 white <"$d/answers"
awk '{p=substr($0,1,length($0)-5);v[NR]=$0;k[NR]=p;n[p]++}END{for(i=1;i<=NR;i++)if(n[k[i]]<=2)print v[i]}' "$d/answers" |while read -r p;do build/paths moves "$start" $p|while read -r w;do echo "$p $w";done;done |"$s/wave.sh" forcedC 115000000 21 6 0 black
awk -F, '$4~/e7e6 (b1c3|f2f4) /&&$5=="unknown"{print $4}' "$d/attacks/data" |MOVE_ORDER=9 "$s/wave.sh" narrow 151000000 22 6 0 white
while read -r id p;do build/paths moves "$start" $p |while read -r w;do echo "$p $w";done;done <"$d/narrow/list" |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" narrowsplit 13700000 19 8 2 white
awk 'NR==1||NR==27||NR==28||NR==29||NR>=52{$1="";sub(/^ /,"");print}' "$d/narrowsplit/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do echo "$p $b";done;done |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" narrowthird 12900000 19 8 2 white
awk 'NR==2{$1="";sub(/^ /,"");print}' "$d/narrowthird/list" |while read -r p;do build/paths moves "$start" $p|while read -r w;do echo "$p $w";done;done |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" swiss 19100000 19 8 2 black
sed -n '2p' "$d/swiss/list"|cut -d' ' -f2- |"$s/wave.sh" q5 271000000 22 6 0 black
awk 'NR==2{$1="";sub(/^ /,"");print}' "$d/swiss/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" q5split 13200000 18 8 2 black
awk -F, '$5=="unknown"{print $4}' "$d/q5split/data" |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" q5counter 18200000 19 8 2 white
awk 'NR==6||NR==7||NR==10{$1="";sub(/^ /,"");print}' "$d/q5split/list" |"$s/wave.sh" q5deep 180000000 22 6 0 black
awk 'NR==6||NR==7||NR==10{$1="";sub(/^ /,"");print}' "$d/q5split/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" q5next 7200000 18 8 2 black
awk 'NR==31||NR==95||NR==139||NR==140{$1="";sub(/^ /,"");print}' "$d/q5next/list" |"$s/wave.sh" q5final 225000000 22 6 0 black
awk 'NR==31||NR==95||NR==139||NR==140{$1="";sub(/^ /,"");print}' "$d/q5next/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" q5route 12900000 18 8 2 black
awk 'NR==2||NR==28||(NR>=167&&NR<=169)||(NR>=200&&NR<=203)||NR==213||NR==214||NR==235||NR==238{$1="";sub(/^ /,"");print}' "$d/q5route/list" |"$s/wave.sh" q5route2 99000000 21 6 0 black
awk -F, '$5=="unknown"{print $4}' "$d/q5counter/data" |MOVE_ORDER=0 DISCOUNT=2 "$s/wave.sh" q5resist 149000000 22 6 0 white
awk -F, '$5=="unknown"&&$4~/ d5d2 /{print $4}' "$d/q5next/data" |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" q5block 9820000 18 8 2 white
