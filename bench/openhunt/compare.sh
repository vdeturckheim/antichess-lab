#!/usr/bin/env bash
# Check previous external run keys, conservatively flag placement-only matches.
set -euo pipefail
export LC_ALL=C
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
echo -e 'winner\tnodes\tkey\tfen\tprior_key\tprior_fen\tprior_board_turn'
for batch in "$@";do
  while IFS=$'\t' read -r file winner n path;do
    read -ra p <<< "$path"
    fen=$(build/paths fen "$start" "${p[@]}")
    printf '%s\t%s\t%s\t%s\n' "$winner" "$n" "${path// /}" "$fen"
  done <"$batch/certificates.tsv"
done >"$d/current"
for src in bench/frontier/results/{almost,children,deeper,deeper3,depth2,endnet,ext,focused,highpromotion,layered,minor,openings,residual2,rook,split,third};do
  awk -F, 'NR==FNR{if($2=="win"||$2=="loss")solved[$1]=$2;next}
    {split($0,t,"\t");if(t[1] in solved)print t[1]"\t"t[2]"\t"solved[t[1]]}' \
    "$src/results.csv" "$src/input.tsv"
done >"$d/prior"
awk -F'\t' 'NR==FNR{
  split($2,a," ");turn=(a[2]=="b"?"black":"white")
  winner=($3=="win"?turn:(turn=="black"?"white":"black"))
  key[$1]=winner;fen[$2]=winner;board[a[1]" "a[2]]=1;next
}
{
  split($4,a," ")
  if(($4 in fen)&&fen[$4]!=$1)exit 1
  print $0"\t"($3 in key)"\t"($4 in fen)"\t"((a[1]" "a[2]) in board)
}' "$d/prior" "$d/current"
