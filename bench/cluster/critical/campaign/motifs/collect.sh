#!/usr/bin/env bash
# In d6-48, after trial.sh mt1 then SLICE=1 trial.sh match-1, etc.
set -euo pipefail
export LC_ALL=C
umask 077
mkdir "$1"
out=$1
n=$(wc -l <mt1/pairs)
for ((i=0;i*60<n;i++));do
  dir=match-$i
  if ((i==0));then dir=mt1;fi
  cat "$dir/outcomes" >>"$out/outcomes"
  cat "$dir/wins" >>"$out/wins"
  tail -1 "$dir/trial.csv" >>"$out/timing"
done
cd "$out"
awk -v n="$n" 'NF!=5||seen[$1]++{bad=1}
  $3==-1||$5==-1{print $1}
  END{if(bad||NR!=n)exit 1}' outcomes |sort >expected
../audit <wins >verified
awk '$2!=1{exit 1}{print $1}' verified|sort |diff expected -
awk '{m+=($3==-1);b+=($5==-1);both+=($3==-1&&$5==-1);a+=($3==1);c+=($5==1)}END{print NR,m,b,both,a,c}' outcomes
awk '{s+=$3}END{print NR,s}' verified
gzip -cn wins >wins.tsv.gz
if [[ -v INSTALL_VERIFIED ]];then
  mkdir json
  awk -F'\t' 'FILENAME==ARGV[1]{ok[$1]=1;next}
    FILENAME==ARGV[2]{if(!$2&&$1 in ok)pending[$1]=1;next}
    $1 in pending{file="json/"$1".json";print $2 >file;close(file)}' verified ../latest.tsv wins
  for f in json/*.json;do
    [[ -s $f ]] || continue
    ln "$f" "../trees/$(basename "$f")" || test -s "../trees/$(basename "$f")"
  done
  echo "eligible $(find json -name '*.json'|wc -l)"
fi
