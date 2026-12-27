#!/usr/bin/env bash
# Supply four frozen worker directories (A, B, C, D) and a fresh output path.
set -euo pipefail
[[ $# == 5 ]]
export LC_ALL=C
out=$5
mkdir "$out"
p=bench/c4gpu/early
for bin in harvest relocate lift;do
  g++ -O3 -mcpu=native -std=c++20 -I. "$p/$bin.cpp" -o "$out/$bin"
done
workers=(A B C D)
for id in "${workers[@]}";do
  d=$out/$id
  mkdir "$d"
  cp "$1"/{all.tsv,seed} "$d/"
  cp "$1/trees/certificates.tsv" "$d/journal"
  awk -F '\t' -v id="$id" 'FILENAME==ARGV[1]{active[$2];next}
    !$2&&($7 in active){print id $1"\t"$7}' "$1/todo.tsv" "$1/status.tsv" >>"$out/targets"
  shift
done
cd "$out"
for id in "${workers[@]}";do
  cat "$id/all.tsv" targets >"$id/registered"
  ./harvest "$id/registered" targets "$id/journal" >"$id/hits"
done
for id in "${workers[@]}";do
  echo "Worker $id"
  mkdir "$id"/{local,pooled}
  awk -v id="$id" 'substr($1,1,1)==id{print substr($0,2)}' "$id/hits" >"$id/local.tsv"
  awk -F '\t' -v id="$id" 'substr($1,1,1)==id{k=substr($1,2)
    if(!(k in p)||length($2)<length(p[k]))p[k]=$2}
    END{for(k in p)print k"\t"p[k]}' ?/hits >"$id/pooled.tsv"
  for kind in local pooled;do
    cat "$id/journal" "$id/$kind.tsv" >"$id/$kind/certificates.tsv"
    ./lift "$id/$kind" "$id/$kind-out" "$id/seed" <"$id/all.tsv"
  done
  awk -F '\t' 'FILENAME==ARGV[1]{if(!$2)o[$1];next}
    ($1 in o)&&$2{n++;j+=$6~/json$/}END{print "additional paths",n+0,"including joins",j+0}' \
    "$id/local-out/status.tsv" "$id/pooled-out/status.tsv"
  awk -F '\t' -v id="$id" 'FILENAME==ARGV[1]{p[$1];next}
    substr($1,1,1)==id&&!(substr($1,2) in p){print substr($0,2)}' "$id/pooled.tsv" targets >"$id/rest"
  ./relocate "$id/all.tsv" "$id/rest" "$id/journal" >"$id/relocated.tsv"
done
