#!/usr/bin/env bash
# Run in a d6-48 worker with a fresh scratch path and the live leaf environment.
set -euo pipefail
umask 077
export OMP_NUM_THREADS=2 LC_ALL=C
mkdir "$1"
cd "$1"
for f in server request gpu cold plain search.db .frontier;do ln -s ../$f .;done
mkdir results
files=(../latest.tsv ../trees-joined/children.tsv ../all.tsv ../trees/certificates.tsv)
ok=0
for attempt in {1..12};do
  before=$(stat -c '%s %y' "${files[@]}")
  cp --reflink=auto "${files[@]}" .
  if [[ $before == "$(stat -c '%s %y' "${files[@]}")" && -s latest.tsv && -s children.tsv ]];then ok=1;break;fi
  sleep 1
done
((ok))
mv certificates.tsv results/
# There are no promotions at these depths in this opening.
awk -F'\t' '
  FILENAME==ARGV[1]&&!$2&&$3==1&&$4>1&&length($1)<=29{p[$1]=1}
  FILENAME==ARGV[1]&&!$2&&length($1)<=33&&substr($1,1,length($1)-4) in p{print $1"\t"$7}
  FILENAME!=ARGV[1]&&length($1)<=33&&substr($1,1,length($1)-4) in p{print}
' latest.tsv children.tsv |sort -u >target
cp target retry1
i=0
for mode in material128 counter128 bands128 negamax128;do
  i=$((i+1))
  [[ -s retry$i ]] || break
  budget=60000000
  if ((i>2));then budget=120000000;fi
  split -d -l "$((1800000000/budget))" "retry$i" "part$i."
  for file in part"$i".??;do
    PROOFS=$PWD/results SCORES=$PWD/$file.scores ./gpu "$budget" 0 "$mode" <"$file" >"$file.csv"
    tail -1 "$file.csv" >>measurements
    cat "$file.scores" >>"scores$i"
  done
  awk 'FILENAME==ARGV[1]{if(!$5)a[$1]=1;next}$1 in a' "scores$i" target >"retry$((i+1))"
done
cat all.tsv target | ../lift.base results joined ../seed 2>replay
awk -F'\t' 'FILENAME==ARGV[1]{if(!$2)a[$1]=$7;next}
  $2 && $1 in a && a[$1]==$7 && length($1)<=25 && $6~/^joined\/x.*json$/ {print $1,$2,$6}' latest.tsv joined/status.tsv >delta
while read -r key sign file;do
  printf '%s\t' "$key"
  tr -d '\n' <"$file"
  echo
done <delta >gains
if [[ -s gains ]];then
  ../audit <gains >audit.tsv
  diff -u <(awk '{print $1,$2}' delta) <(awk '{print $1,$2}' audit.tsv)
  gzip -cn gains >gains.tsv.gz
fi
