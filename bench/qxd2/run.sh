#!/usr/bin/env bash
set -euo pipefail
s=bench/openhunt
d=build/hunt
mkdir -p "$d/q5next"
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
if [[ ! -f $d/q5next/list ]];then
  gzip -dc "$s/results0/trials.csv.gz" |awk -F, '$1=="q5next"{print $2,$4}' >"$d/q5next/list"
fi
awk '$1==23||$1==24||$1==31||$1==95||$1==139||$1==140{$1="";sub(/^ /,"");print}' "$d/q5next/list" |MOVE_ORDER=117 DISCOUNT=2 "$s/wave.sh" qxAlpha 292000000 22 6 0 black
awk '$1==23||$1==24||$1==31||$1==95||$1==139||$1==140{$1="";sub(/^ /,"");print}' "$d/q5next/list" |MOVE_ORDER=593 DISCOUNT=1 "$s/wave.sh" qxBeta 184000000 22 6 1 black
awk '$1==95||$1==128||$1==129||$1==31||$1==139||$1==140||$1==23||$1==24{$1="";sub(/^ /,"");print}' "$d/q5next/list" |MOVE_ORDER=592 DISCOUNT=2 "$s/wave.sh" qxCounter 109000000 21 6 0 white
awk '$1==23||$1==24||$1==128||$1==129{$1="";sub(/^ /,"");print}' "$d/q5next/list" |while read -r p;do build/paths moves "$start" $p |while read -r b;do echo "$p $b";done;done|DEPTH=21 MOVE_ORDER=0 "$s/wave.sh" qxCut 13800000 19 8 2 white
awk -F, '$5=="unknown"{print $4}' "$d/qxCut/data" |while read -r p;do build/paths moves "$start" $p|while read -r w;do echo "$p $w";done;done|DEPTH=23 MOVE_ORDER=0 "$s/wave.sh" qxFirst 28200000 20 9 2 black
awk -F, '$5=="unknown"&&($2==56||$2==71){print $4}' "$d/qxCut/data" |DISCOUNT=1 MOVE_ORDER=0 "$s/wave.sh" qxBan 325000000 23 8 2 white
awk '$1==31||$1==95||$1==139||$1==140{$1="";sub(/^ /,"");print}' "$d/q5next/list" |while read -r p;do build/paths moves "$start" $p |while read -r b;do echo "$p $b";done;done |DEPTH=22 MOVE_ORDER=0 "$s/wave.sh" qxCut2 22100000 19 8 2 white
sed -n '5p' "$d/qxFirst/list" |cut -d' ' -f2-|while read -r p;do build/paths moves "$start" $p |while read -r b;do echo "$p $b";done;done |DEPTH=24 MOVE_ORDER=0 "$s/wave.sh" qxCross 16700000 19 8 2 white
awk '$1==5||$1>=44{$1="";sub(/^ /,"");print}' "$d/qxFirst/list" |DISCOUNT=1 MOVE_ORDER=9 "$s/wave.sh" qxCommon 219000000 22 6 0 black
awk -F, '$5=="unknown"{print $4}' "$d/qxCross/data" |while read -r p;do build/paths moves "$start" $p|while read -r w;do echo "$p $w";done;done |DISCOUNT=1 MOVE_ORDER=9 "$s/wave.sh" qxMeet 112000000 21 6 0 black
awk '$1==40||$1==48||$1==24||$1==10{$1="";sub(/^ /,"");print}' "$d/qxCut2/list" |MOVE_ORDER=9 DISCOUNT=1 "$s/wave.sh" qxThreat 98500000 21 6 0 white
sed -n '7p' "$d/qxMeet/list"|cut -d' ' -f2-|while read -r p;do build/paths moves "$start" $p d7b5|while read -r w;do echo "$p d7b5 $w";done;done |MOVE_ORDER=9 "$s/wave.sh" qxBishop 148000000 22 6 0 black
gzip -dc "$s/results0/trials.csv.gz" |awk -F, '$1=="q5route"&&($2==168||$2==201||$2==202||$2==213||$2==214||$2==235||$2==238){print $4}' |while read -r p;do build/paths moves "$start" $p |while read -r b;do echo "$p $b";done;done|DEPTH=21 MOVE_ORDER=0 "$s/wave.sh" qxBack 16400000 19 8 2 white
awk '$1==1||$1==12{$1="";sub(/^ /,"");print}' "$d/qxMeet/list" |while read -r p;do build/paths moves "$start" $p |while read -r b;do echo "$p $b";done;done|DEPTH=22 MOVE_ORDER=0 "$s/wave.sh" qxCheck 24500000 19 8 2 white
awk -F, '$5=="unknown"{print $4}' "$d/qxCheck/data" |while read -r p;do build/paths moves "$start" $p|while read -r w;do echo "$p $w";done;done |DISCOUNT=1 MOVE_ORDER=9 "$s/wave.sh" qxDeep 153000000 22 6 0 black
awk -F, '$5=="unknown"&&$2<=62{print $4}' "$d/qxBack/data" |while read -r p;do build/paths moves "$start" $p|while read -r w;do echo "$p $w";done;done |DEPTH=23 MOVE_ORDER=0 "$s/wave.sh" qxReply 32200000 20 8 2 black
{ awk '$1==1||$1==11||$1==15{$1="";sub(/^ /,"");print}' "$d/qxDeep/list";sed -n '1,2p' "$d/qxBishop/list" |cut -d' ' -f2-; } |while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |DISCOUNT=1 MOVE_ORDER=9 "$s/wave.sh" qxTactics 89500000 21 6 0 black
awk -F, '$5=="unknown"&&$2<=35{print $4}' "$d/qxBack/data" |DISCOUNT=1 MOVE_ORDER=9 "$s/wave.sh" qxWall 218000000 22 6 0 white
sed -n '9p' "$d/qxDeep/list" |cut -d' ' -f2-|while read -r p;do build/paths moves "$start" $p |while read -r b;do echo "$p $b";done;done |DEPTH=21 MOVE_ORDER=0 "$s/wave.sh" qxQueen 19600000 19 8 2 white
awk '$1==4||$1==13||$1==14{$1="";sub(/^ /,"");print}' "$d/qxTactics/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |DISCOUNT=1 MOVE_ORDER=9 "$s/wave.sh" qxRook 155000000 22 6 0 black
awk '$1==5||$1==9||$1==19||$1==27{$1="";sub(/^ /,"");print}' "$d/qxRook/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" qxKing 17200000 19 8 2 black
awk -F, '$5=="unknown"&&$14!=0{print $4}' "$d/qxKing/data" |MOVE_ORDER=9 "$s/wave.sh" qxLast 188000000 22 6 0 black
awk -F, '$5=="unknown"{print $4}' "$d/qxQueen/data" |while read -r p;do build/paths moves "$start" $p |while read -r w;do echo "$p $w";done;done|DEPTH=22 MOVE_ORDER=0 "$s/wave.sh" qxExit 19600000 19 8 2 black
awk '$1==33||$1==35{$1="";sub(/^ /,"");print}' "$d/qxRook/list" |while read -r p;do build/paths moves "$start" $p |while read -r b;do echo "$p $b";done;done |DEPTH=22 MOVE_ORDER=0 "$s/wave.sh" qxMinor 21900000 19 8 2 white
{ sed -n '7p' "$d/qxExit/list" |cut -d' ' -f2-|sed 's/$/ b8b2/';sed -n '38p' "$d/qxKing/list"|cut -d' ' -f2-|sed 's/$/ f4h2/'; }|while read -r p;do build/paths moves "$start" $p|while read -r w;do echo "$p $w";done;done |MOVE_ORDER=9 "$s/wave.sh" qxExchange 184000000 22 6 0 black
awk -F, '$5=="unknown"{print $4}' "$d/qxMinor/data" |while read -r p;do build/paths moves "$start" $p |while read -r w;do echo "$p $w";done;done |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" qxEnd 11600000 18 8 2 black
awk -F, '$5=="unknown"{print $4}' "$d/qxWall/data" |while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done |DEPTH=21 MOVE_ORDER=0 "$s/wave.sh" qxFence 21400000 19 8 2 white
sed -n '2p' "$d/qxExchange/list"|cut -d' ' -f2-|while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |MOVE_ORDER=9 "$s/wave.sh" qxAttack 176000000 22 6 0 black
{ sed -n '30p' "$d/qxKing/list";sed -n '4p' "$d/qxExchange/list"; } |cut -d' ' -f2-|while read -r p;do build/paths moves "$start" $p|while read -r b;do echo "$p $b";done;done |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" qxPair 12700000 19 8 2 white
awk '$1==1||$1==8||$1==9||$1==11||$1==22||$1==25{$1="";sub(/^ /,"");print}' "$d/qxFence/list" |MOVE_ORDER=9 "$s/wave.sh" qxBrick 246000000 22 6 0 white
awk '$1==10||$1==16||$1==17{$1="";sub(/^ /,"");print}' "$d/qxAttack/list" |while read -r p;do build/paths moves "$start" $p|while read -r b;do build/paths moves "$start" $p "$b"|while read -r w;do echo "$p $b $w";done;done;done |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" qxPressure 19600000 19 8 2 black
sed -n '1p' "$d/qxFence/list"|cut -d' ' -f2-|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done |MOVE_ORDER=117 DISCOUNT=2 "$s/wave.sh" qxFinal 167000000 22 6 0 white
sed -n '4p' "$d/qxFinal/list"|cut -d' ' -f2-|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done |MOVE_ORDER=0 DEPTH=19 "$s/wave.sh" qxFork 14300000 19 8 2 white
awk -F, '$5=="unknown"{print $4}' "$d/qxFork/data" |MOVE_ORDER=9 "$s/wave.sh" qxFocus 151000000 22 6 0 white
sed -n '3p' "$d/qxFinal/list"|cut -d' ' -f2-|while read -r p;do build/paths moves "$start" $p|while read -r w;do echo "$p $w";done;done |DEPTH=20 MOVE_ORDER=0 "$s/wave.sh" qxSpot 7740000 18 8 2 black
sed -n '71p' "$d/qxCut/list"|cut -d' ' -f2-|while read -r p;do build/paths moves "$start" $p|while read -r w;do build/paths moves "$start" $p "$w"|while read -r b;do echo "$p $w $b";done;done;done |MOVE_ORDER=117 DISCOUNT=2 "$s/wave.sh" qxKnight 122000000 22 6 0 white
awk -F, '$5=="unknown"&&$2>=22&&$2<=43{print $4}' "$d/qxFirst/data" |MOVE_ORDER=117 DISCOUNT=2 "$s/wave.sh" qxRally 78600000 21 6 0 white
awk '$1==2||$1==4||$1==5{$1="";sub(/^ /,"");print}' "$d/qxKnight/list" |MOVE_ORDER=9 DISCOUNT=1 "$s/wave.sh" qxRetry 143000000 22 6 0 white
awk '$1==2||$1==4||$1==5{$1="";sub(/^ /,"");print}' "$d/qxKnight/list" |MOVE_ORDER=593 DISCOUNT=1 "$s/wave.sh" qxAlt 177000000 22 6 1 white
