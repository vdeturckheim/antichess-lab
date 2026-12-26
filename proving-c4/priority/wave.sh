#!/bin/bash
set -eu
export base=build/c4root/$1
mkdir -p "$base"
cp "$base.tsv" "$base/input"
export order=$2 cap=$3 scale=$4 slack=$5 depth=$6 target=$8
seq $(wc -l <"$base/input")|xargs -n1 -P "$7" bash -ec '
 f=$base/$1;test ! -e $f.csv || exit 0
 fen=$(sed -n "${1}p" "$base/input"|cut -f2)
 if [[ $target == white ]];then
  TARGET_COLOR=white MOVE_ORDER=$order CLOSED_BITS=20 BLACK_DEPTH=$depth RESET_LAYER=1 DISCOUNT=1 REPACK=1 DAG_ONLY=1 DAG_OUT=$f.dag build/c4root/mixwhite $cap 21 $scale $slack $f.json <<<"$fen" >$f.t 2>$f.log
  if test -s $f.dag;then build/knight/check "$fen" $f.dag >$f.checked;fi
 else
  TARGET_COLOR=black MOVE_ORDER=$order CLOSED_BITS=20 BLACK_DEPTH=$depth RESET_LAYER=1 DISCOUNT=1 REPACK=1 DAG_ONLY=1 DAG_OUT=$f.dag build/c4root/mixblack $cap 21 $scale $slack $f.json <<<"$fen" >$f.t 2>$f.log
  if test -s $f.dag;then build/c4root/dagcheck "$fen" $f.dag >$f.checked;fi
 fi
 mv $f.t $f.csv
' _
