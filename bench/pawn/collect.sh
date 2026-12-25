#!/usr/bin/env bash
set -euo pipefail
d=build/pawn
r=bench/pawn/results
count=6 suffix=
if [[ ${2:-} == large ]];then
  d=build/pawn/large
  r=bench/pawn/large
  count=1 suffix=7
fi
mkdir -p "$r"
echo 'material,turn,wins,draws,losses,max_plies' >"$r/results.csv"
echo 'material,move,winning_types,positions,fen' >"$r/promotions.csv"
echo 'material,slots,gpu_s,verify_s' >"$r/jobs.csv"
: >"$r/tables.sha256"
for type in N B R Q K;do
  p=$type$suffix
  if [[ ${1:-} == partial && ! -s $d/$p.csv ]];then continue;fi
  awk -F, '$2=="w"||$2=="b"' "$d/$p.csv" >>"$r/results.csv"
  awk -F, '$2=="capture"||$2=="push"' "$d/$p.csv" >>"$r/promotions.csv"
  for ext in log sha256;do test "$(wc -l <"$d/$p.$ext")" -eq "$count";done
  cat "$d/$p.log" >>"$r/jobs.csv"
  cat "$d/$p.sha256" >>"$r/tables.sha256"
done
awk -F, 'function C(n,k, v,i){v=1;for(i=1;i<=k;i++)v=v*(n-i+1)/i;return v}
FNR==1{next}
NR==FNR{n=length($1)-2;if(seen[$1,$2]++||$3+$4+$5!=48*C(63,n))exit 1; mats[$1]=n;next}
{if(dup[$1,$2,$3]++||!($1 in mats))exit 1;t[$1,$2]+=$4}
END{for(m in mats){
 n=mats[m]
 if(t[m,"push"]!=2*C(61,n)+6*C(60,n) || t[m,"capture"]!=8*C(63,n)-2*C(62,n)-6*C(61,n))exit 1
}}' "$r/results.csv" "$r/promotions.csv"
