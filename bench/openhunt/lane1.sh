#!/usr/bin/env bash
set -euo pipefail
s=bench/openhunt
d=build/hunt
mkdir -p "$d"
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
build/paths moves "$start" g1h3 e7e6 |while read -r w;do echo "g1h3 e7e6 $w";done |"$s/wave.sh" knight 125000000 21 6 0 black
for q in 'c8a6 b5a6 b8a6' 'b8a6 b5a6 c8a6';do build/paths moves "$start" c2c4 b7b5 c4b5 $q |while read -r w;do echo "c2c4 b7b5 c4b5 $q $w";done;done |"$s/wave.sh" exchange 53000000 20 6 0 black
for m in h3g5 b2b4 e2e3 d2d3 b2b3 g2g4 c2c4;do build/paths moves "$start" g1h3 e7e6 "$m" |while read -r b;do echo "g1h3 e7e6 $m $b";done;done |DEPTH=20 DISCOUNT=1 MOVE_ORDER=0 "$s/wave.sh" white 11800000 18 8 2 white
for q in 'h3g5 d8g5' 'b2b4 f8b4';do build/paths moves "$start" g1h3 e7e6 $q |while read -r w;do echo "g1h3 e7e6 $q $w";done;done |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" forced 20800000 19 8 2 black
awk -F, '$5=="unknown"&&$4~/^g1h3 e7e6 (g2g4|d2d3|h3g5|b2b4) /{print $4}' "$d/white/data" |MOVE_ORDER=9 "$s/wave.sh" white2 127000000 21 6 0 white
awk -F, '$4~/^g1h3 e7e6 h3g5 /&&$5=="unknown"{print $4}' "$d/forced/data" |"$s/wave.sh" knightdeep 165000000 22 6 0 black
while read -r idx p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done <"$d/knightdeep/list" |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" queen 18800000 19 8 2 black
awk -F, '$5=="unknown"{q=substr($4,1,length($4)-5);p[NR]=q;v[NR]=$4;n[q]++}END{for(i=1;i<=NR;i++)if(v[i]&&n[p[i]]<=2)print v[i]}' "$d/queen/data" |"$s/wave.sh" queen2 145000000 21 6 0 black
awk -F, '$5=="unknown"{print $4}' "$d/queen/data" |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" counter 10700000 18 8 2 white
awk -F, '$4~/h3g5 d8g5 b2b4 f8b4/&&$5=="unknown"{print $4}' "$d/queen/data" |while read -r p;do build/paths moves "$start" $p|while read -r b;do echo "$p $b";done;done >"$d/cross"
while read -r p;do build/paths moves "$start" $p|while read -r w;do echo "$p $w";done;done <"$d/cross" |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" triple 25500000 19 8 2 black
awk 'NR==2||NR==5{$1="";sub(/^ /,"");print}' "$d/queen2/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |"$s/wave.sh" capture 121000000 21 6 0 black
awk 'NR==7{$1="";sub(/^ /,"");print}' "$d/queen2/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" queenF 6510000 18 8 2 black
awk 'NR==1||NR==10{$1="";sub(/^ /,"");print}' "$d/capture/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" rook 9800000 18 8 2 black
awk -F, '$5=="unknown"{print $4}' "$d/rook/data" |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" rookcounter 13600000 19 8 2 white
awk -F, '$5=="unknown"&&$4~/f1g2 (b7b5|b7b6|b8a6) /{print $4}' "$d/rook/data" |"$s/wave.sh" rookdeep 206000000 22 6 0 black
awk -F, '$5=="unknown"&&$4~/g5d2 d1d2 (g7g5|e8e7|f8d6|f8a3|g8e7) /{print $4}' "$d/queenF/data" |"$s/wave.sh" f3deep 168000000 22 6 0 black
awk -F, '$5=="unknown"{print $4}' "$d/queenF/data" |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" queenFC 17300000 19 8 2 white
awk -F, '$5=="unknown"&&$4~/g5g2 f1g2 /{print $4}' "$d/rookcounter/data" |"$s/wave.sh" rookfinish 128000000 21 6 0 white
awk -F, '$5=="unknown"&&$4!~/ a7a5 /{print $4}' "$d/queenFC/data" |MOVE_ORDER=9 "$s/wave.sh" queenFC2 152000000 22 6 0 white
while read -r idx p;do build/paths moves "$start" $p|while read -r b;do echo "$p $b";done;done <"$d/queenFC2/list" |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" queenFC3 9800000 18 8 2 white
awk 'NR==4||NR==5{$1="";sub(/^ /,"");print}' "$d/f3deep/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" a3 8000000 18 8 2 black
awk 'NR==7||NR==10||NR==11||NR==15||NR==37||NR==38||NR==42{$1="";sub(/^ /,"");print}' "$d/a3/list" |"$s/wave.sh" a3deep 146000000 22 6 0 black
awk 'NR==10||NR==11||NR==15||NR==37||NR==38||NR==42{$1="";sub(/^ /,"");print}' "$d/a3/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" a3line 7760000 18 8 2 black
awk 'NR==2||NR==3||NR==6||NR==7{$1="";sub(/^ /,"");print}' "$d/rookfinish/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do echo "$p $b";done;done |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" rookexpand 13800000 19 8 2 white
awk -F, '$5=="unknown"{print $4}' "$d/exchange/data" |while read -r p;do build/paths moves "$start" $p|while read -r b;do echo "$p $b";done;done |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" exchangeW 7020000 18 8 2 white
awk -F, '$5=="unknown"&&$4~/c8a6 b5a6 b8a6 (a2a4|b1a3) /{print $4}' "$d/exchangeW/data" |"$s/wave.sh" exchangeW2 164000000 22 6 0 white
awk 'NR>=20&&NR<=29{$1="";sub(/^ /,"");print}' "$d/triple/list" |while read -r p;do build/paths moves "$start" $p |while read -r b;do echo "$p $b";done;done |DEPTH=18 MOVE_ORDER=0 "$s/wave.sh" crossW 9150000 18 8 2 white
awk 'NR%2==1&&NR<=7{$1="";sub(/^ /,"");print}' "$d/crossW/list" |while read -r p;do build/paths moves "$start" $p |while read -r w;do echo "$p $w";done;done |"$s/wave.sh" recapture 104000000 21 6 0 black
