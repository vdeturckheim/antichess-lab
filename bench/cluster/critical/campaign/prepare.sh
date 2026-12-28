#!/usr/bin/env bash
# From focus/lane with the running full-arena service. No journal edits.
set -euo pipefail
src=$(realpath "$1")
id=$2
mkdir ../d6-48
cd ../d6-48
mkdir trees book
case "$id" in 1|3) touch pace6;;esac
for tool in .frontier server request cold plain gpu search.db archive search lift.base rank.jitter schedule.awk;do
  ln -s "../lane/$tool" .
done
ln -s lift.base lift
ln -s ../lane/probe probe.base
d="$src/bench/cluster/critical/campaign"
g++ -O3 -std=c++20 "$d/attack.cpp" -o attack
g++ -O3 -std=c++20 "$d/refill.cpp" -o refill
g++ -O3 -std=c++20 -I"$src" "$d/audit.cpp" -o audit
echo "$id" >policy.offset
install -m755 "$d/probe.sh" probe
install -m755 "$d/govern.sh" rank.native
awk -v rank="$id" '$1!~/f2f3$/{if(n++%4==rank)print "x"$0}' "$src/bench/c4root/d6.tsv" >seed
[[ -s seed ]]
cp seed all.tsv
cd ../lane
for dest in . ../d6-48;do
  sed -e 's/seq 1 1600/seq 1 50000/' \
      -e 's/wave%15==1/wave%100==1/' \
      -e '/^safe(){/a\  [[ ! -e STOP48 ]] || exit 0' \
      -e '/^  touch "\$d\/complete"/a\  if [[ $PWD == */d6-48 && -e pace6 ]];then sleep 6;fi' \
      loop120 >"$dest"/loop48
  bash -n "$dest"/loop48
done
cp "$src/bench/cluster/critical/campaign/watch.sh" .
