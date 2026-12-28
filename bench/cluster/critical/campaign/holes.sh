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
if [[ ${PLAN:-} == b6 ]];then
  # Regenerate legal fourth moves. Keep siblings in a group even when they
  # have not yet entered the adaptive graph. An absent edge is never solved.
  awk -F'\t' 'length($1)==25&&!$2{print $1"\t"$7}' latest.tsv |
    ../../../expand | awk 'substr($1,26)=="b5b6"' >plans
  cat plans >>all.tsv
  ../../../expand <plans >replies
  awk -F'\t' 'FILENAME==ARGV[1] && $2{done[$1]=1;next}
    FILENAME!=ARGV[1] && !($1 in done) && !(substr($1,1,29) in done)' latest.tsv replies |
    sort -u >target
  modes="counter128 material128"
  if [[ -v FOLLOW ]];then
    # Use the previous lift to focus on newly exposed last defenses.
    prev="../$FOLLOW"
    awk 'FILENAME==ARGV[1] && $5==1{won[substr($1,1,29)]=1;next}
         FILENAME==ARGV[2] && $1 in won && !$2 && $3==1{near[$1]=1;next}
         FILENAME==ARGV[3] && length($1)==33 && substr($1,1,29) in near && !$2{print $1}' \
      <(cat "$prev"/scores[12]) "$prev/joined/status.tsv" <(cat "$prev/joined/status.tsv") >keys
    awk 'FILENAME==ARGV[1]{k[$1]=1;next}$1 in k' keys "$prev/target" >last
    mv last target
    cat "$prev"/{all.tsv,target} >all.tsv
    cp "$prev/results/certificates.tsv" results/
    cp "$prev/latest.tsv" latest.tsv
    modes="bands128 negamax128"
  fi
else
awk -F'\t' '
  FILENAME==ARGV[1]&&!$2&&$3==1&&$4>1&&length($1)<=29{p[$1]=1}
  FILENAME==ARGV[1]&&!$2&&length($1)<=33&&substr($1,1,length($1)-4) in p{print $1"\t"$7}
  FILENAME!=ARGV[1]&&length($1)<=33&&substr($1,1,length($1)-4) in p{print}
' latest.tsv children.tsv |sort -u >target
  modes="material128 counter128 bands128 negamax128"
fi
cp target retry1
i=0
for mode in $modes;do
  i=$((i+1))
  [[ -s retry$i ]] || break
  budget=60000000
  if ((i>2)) || [[ -v FOLLOW ]];then budget=120000000;fi
  split -d -l "$((1800000000/budget))" "retry$i" "part$i."
  for file in part"$i".??;do
    if [[ -v UNTIL ]];then (( $(date +%s)<UNTIL )) || exit 0;fi
    while (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)<46000000 ));do
      if [[ -v UNTIL ]];then (( $(date +%s)<UNTIL )) || exit 0;fi
      sleep 3
    done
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
