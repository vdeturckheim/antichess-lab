#!/usr/bin/env bash
# From focus/d6-48. Same environment as watch.sh. New directory per run.
set -euo pipefail
export LC_ALL=C OMP_NUM_THREADS=2
umask 077
mkdir "$1"
cd "$1"
for f in server request gpu cold plain search.db .frontier;do ln -s ../$f .;done
mkdir results
if [[ -v SLICE ]];then
  sed -n "$((SLICE*60+1)),$((SLICE*60+60))p" ../mt1/pairs >pairs
else
cp ../latest.tsv status
awk -F'\t' '(length($1)==25||length($1)==33)&&!$2&&$3>=2{print $1"\t"$7}' status >parents
../../../expand <parents >all
"$POLICY" rank "$MODEL" <parents >rank
# Keep only pairs where the two policies prefer different unresolved moves.
awk -F'\t' '
  FILENAME==ARGV[1]{if(length($1)<=38&&$2)done[$1]=1;next}
  FILENAME==ARGV[2]{fen[$1]=$2;next}
  !($2 in done){
    if(!($2 in fen))exit 2
    if(!($1 in x)||$3+0>s[$1]){x[$1]=$2;s[$1]=$3+0}
    if(!($1 in y)||$4+0<b[$1]||($4+0==b[$1]&&$2<y[$1])){y[$1]=$2;b[$1]=$4+0}
  }
  END{for(p in x)if(x[p]!=y[p])print length(p)"\t"p"\t"x[p]"\t"fen[x[p]]"\t"y[p]"\t"fen[y[p]]}
' status all rank |sort -k1,1n -k2,2 >pairs
fi
awk -F'\t' 'NR<=60{if(NR%2)print $3"\t"$4;print $5"\t"$6;if(!(NR%2))print $3"\t"$4}' pairs >batch
[[ -s batch ]]
wc -l pairs batch
while (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)<46000000 ));do
  (( $(date +%s)<UNTIL )) || exit 2
  sleep 3
done
(( $(date +%s)<UNTIL ))
PROOFS=$PWD/results SCORES=$PWD/scores ./gpu 15000000 0 counter128 <batch >trial.csv
tail -1 trial.csv
{
  if [[ -s results/certificates.tsv ]];then cat results/certificates.tsv;fi
  for f in results/*.json;do
    [[ -s $f ]] || continue
    k=$(basename "$f" .json)
    printf '%s\t' "$k"
    tr -d '\n' <"$f"
    echo
  done
} >proofs
: >checked
if [[ -s proofs ]];then ../audit <proofs >checked;fi
diff -u <(awk '$5{print $1,$5}' scores|sort) <(awk '{print $1,$2}' checked|sort)
awk -F'\t' 'FILENAME==ARGV[1]{split($0,v," ");o[v[1]]=v[5];next} FNR<=60{
  if(!($3 in o)||!($5 in o))exit 1
  print $2,$3,o[$3],$5,o[$5]
}' scores pairs >outcomes
awk '{m+=($3==-1);b+=($5==-1);both+=($3==-1&&$5==-1);a+=($3==1);c+=($5==1)}END{print NR,m,b,both,a,c}' outcomes
awk -F'\t' 'FILENAME==ARGV[1]{if($2==-1)loss[$1]=1;next}
  $1 in loss{p=substr($1,1,length($1)<=30?25:33)
  if(!seen[p]++)print p"\t{\"outcome\":\"win\",\"children\":[{\"move\":\""substr($1,length(p)+1)"\",\"proof\":"$2"}]}"}' checked proofs >wins
if [[ -s wins ]];then ../audit <wins >verified;wc -l verified;fi
