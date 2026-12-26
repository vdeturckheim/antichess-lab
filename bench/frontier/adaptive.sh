#!/usr/bin/env bash
# Given legal paths with a common side to move, try all moves and replies,
# pool the resulting proofs, and split one promising open plan per root.
set -euo pipefail
d=build/frontier
f=bench/frontier
tag=${TAG:-adaptive}
[[ $tag =~ ^[a-zA-Z][a-zA-Z0-9_-]*$ ]]
base=$d/$tag
mkdir -p "$base"
for tool in expand propagate;do
 c++ -std=c++23 -O3 "$f/$tool.cpp" -o "$base/$tool"
done
c++ -std=c++23 -O3 "$f/dag.cpp" -o "$base/dag"
c++ -std=c++23 -O3 tests/replay.cpp -o "$base/replay.tmp"
mv "$base/replay.tmp" build/replay
roots=$1
side=$(awk 'NR==1{print $3}' "$roots")
case "$side" in w) target=white;; b) target=black;; *) exit 1;; esac
awk -v side="$side" '$3!=side{exit 1}' "$roots"
first=${RESUME:-1}
[[ $first =~ ^[1-9][0-9]*$ ]]
if ((first==1));then
  cp "$roots" "$base/0.next"
  : >"$base/cache"
  : >"$base/pool"
else
  cmp "$roots" "$base/0.next"
  test -f "$base/cache" && test -f "$base/pool" || exit 1
  test -f "$base/$((first-1)).next"
  test ! -e "$base/$first.tsv"
fi
for i in $(seq "$first" "${ROUNDS:-3}");do
 file=$base/$i
 from=$base/$((i-1)).next
 [[ -s $from ]] || break
 "$base/expand" <"$from" | "$base/expand" >"$file.all"
 awk -F'\t' 'FILENAME==ARGV[1]{seen[$1]=1;next}!seen[$2]++' "$base/cache" "$file.all" >"$file.tsv"
 if [[ -s $file.tsv ]];then
   run=$tag-$i
   COMPACT=$base/dag RESET_LAYER=1 BLACK_DEPTH=${DEPTH:-18} TARGET_COLOR=$target \
     bash "$f/deep.sh" "$run" "${SLOTS:-4500000}" "${WORKERS:-4}" "${SCALE:-7}" "${SLACK:-3}" "$file.tsv"
   awk -F'\t' -v dir="$d/$run" '{
      path=dir"/"NR".csv";if((getline row <path)!=1)exit 1;close(path)
      split(row,a,",");print $2"\t"(a[1]=="win"?dir"/"NR".json":"-")
   }' "$file.tsv" >>"$base/cache"
 fi
 awk -F'\t' 'FILENAME==ARGV[1]{file[$1]=$2;next}
    !($2 in file){exit 1}{print $0"\t"file[$2]}' "$base/cache" "$file.all" >>"$base/pool"
 "$base/propagate" "$roots" "$base/$i-" <"$base/pool" >"$file.next"
 n=0
 while IFS=$'\t' read -r key fen;do
   n=$((n+1))
   cert=$base/$i-$n.json
   if [[ -s $cert ]];then
     echo "round $i root $n"
     build/replay "$fen" "$cert"
   fi
 done <"$roots"
done
