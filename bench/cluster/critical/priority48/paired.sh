#!/usr/bin/env bash
# From a live lane. All work occurs in a new private directory.
set -euo pipefail
umask 077
export OMP_NUM_THREADS=2 LC_ALL=C FRONTIER_TT=1
id=$1
mkdir "$2"
cd "$2"
cp ../pull/tried .
cp ../pull/rank48 .
files=(../latest.tsv ../all.tsv ../trees-joined/children.tsv ../trees/certificates.tsv)
for i in {1..25};do
  before=$(stat -c '%s %y' "${files[@]}")
  cp --reflink=auto "${files[@]}" .
  [[ $before == "$(stat -c '%s %y' "${files[@]}")" && -s children.tsv ]] && break
  sleep 1
done
[[ $before == "$(stat -c '%s %y' "${files[@]}")" && -s children.tsv ]]
for f in server request gpu cold plain search.db .frontier; do ln -s "../$f" .;done
case $id in A|D) order="0 48";; *) order="48 0";;esac
for k in $order;do
  mkdir -p "$k/trees"
  cp --reflink=auto certificates.tsv "$k/trees/"
  t=$(date +%s%N)
  ./rank48 latest.tsv children.tsv tried 384 "$k" >"$k/tasks"
  test "$(wc -l <"$k/tasks")" -eq 384
  PROOFS=$PWD/$k/trees SCORES=$PWD/$k/scores ./gpu 1000000 0 material128 <"$k/tasks" >"$k/search"
  cat all.tsv "$k/tasks" | ../lift.base "$k/trees" "$k/joined" ../seed 2>"$k/log"
  u=$(date +%s%N)
  awk -F'\t' 'FILENAME==ARGV[1]{if(!$2)a[$1]=$7;next}
    $2 && $1 in a && a[$1]==$7 && $6~/\/joined\/x.*json$/ && !seen[$7]++ {print $1"\t"$2"\t"$6}' latest.tsv "$k/joined/status.tsv" >"$k/delta"
  echo "$id,$k,$(((u-t)/1000)),$(awk '$5{n++}END{print n+0}' "$k/scores"),$(wc -l <"$k/delta")" | tee -a times
done
