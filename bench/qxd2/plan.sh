#!/usr/bin/env bash
# Reuse verified fragments from both move orders. The final independent
# replay must succeed from the requested prefix, with its own clocks.
set -euo pipefail
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
if [[ ! -s build/hunt/q5next/22.row ]];then
  old=bench/openhunt/results0
  tar xzf "$old/proofs.tar.gz" -C build/hunt q5next/22.dag
  awk -F'\t' '$1=="q5next/22.dag"{print "build/hunt/"$1,$4}' "$old/certificates.tsv" >build/hunt/q5next/22.row
fi
p="c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5d2 c1d2"
if (( $# ));then p+=" $*";fi
fen=$(build/paths fen "$start" $p)
awk -v prefix="$p " '
function put(file,key) {
  if(index(key,prefix)==1&&!done[key]++) print file,substr(key,length(prefix)+1)
}
$1 ~ /\.dag$/{
  file=$1;sub(/^[^ ]+ /,"")
  put(file,$0)
  if(sub("g7g5 c2c7 g8f6 d2g5","g7g5 d2g5 g8f6 c2c7")) put(file,$0)
}' build/hunt/qx*/*.row build/hunt/q5next/22.row |build/paths select "$fen"
