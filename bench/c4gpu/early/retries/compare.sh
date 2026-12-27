#!/usr/bin/env bash
# Run from a stopped worker directory. Arguments are wave and a fresh output path.
set -euo pipefail
export OMP_NUM_THREADS=2 LC_ALL=C
wave=$1
out=$2
case $((wave%4)) in
  1) policies=(balanced parent); budget=4000000; width=204; mode=bands128;;
  2) policies=(parent white); budget=7000000; width=116; mode=counter128;;
  *) exit 2;;
esac
mkdir "$out"
cp estimates trees-joined/todo.tsv latest.tsv spare-runs/tried "$out/"
args=(17 "$wave" 330 "$out/estimates" "$out/todo.tsv" rank.jitter)
./rank.policy "${args[@]}" >"$out/base"
for policy in "${policies[@]}";do
  ./rank.policy "${args[@]}" waves "$out/tried" "$policy" >"$out/$policy"
  awk 'FILENAME==ARGV[1]{a[$1];next}!($1 in a)' "$out/base" "$out/$policy" >"$out/$policy.only"
done
worker=$PWD
cd "$out"
awk '!a[$1]++' "${policies[0]}.only" "${policies[1]}.only" >union
test -s union || { echo "No replacements";exit 0; }
split -l "$width" union job
for j in job??;do
  mkdir "$j.raw"
  PROOFS=$j.raw SCORES=$j.score "$worker/search" "$budget" 0 "$mode" <"$j" >"$j.csv"
done
for m in "${policies[@]}";do
  mkdir "$m.tree"
  while read -r key rest;do
    for file in job??.raw/"$key.json";do
      if test -s "$file";then ln "$file" "$m.tree/";fi
    done
  done <"$m.only"
  awk -F '\t' 'FILENAME==ARGV[1]{p[substr($1,1,length($1)-($1~/[18][nbrqk]$/?5:4))]=1;next}
    $1 in p && $2==0 {print $1"\t"$7}' "$m.only" latest.tsv >"$m.parents"
  cat "$m.only" "$m.parents" >"$m.all"
  "$worker/lift.base" "$m.tree" "$m.checked" "$m.parents" <"$m.all"
  awk -F '\t' 'FILENAME==ARGV[1]{a[$1];next}
    $1 in a && $2==1 && $6~/json$/{n++;white+=$7~/ w /}
    END{print FILENAME,"parent wins",n+0,"white",white+0}' "$m.parents" "$m.checked/status.tsv"
done
