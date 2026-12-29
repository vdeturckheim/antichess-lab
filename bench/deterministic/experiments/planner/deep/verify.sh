#!/usr/bin/env bash
# Rebuild from the four frozen graph extracts and the earlier reuse study.
set -euo pipefail
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
d=$(cd "$here/../../.." && pwd)
bin=$(realpath "${1:?deterministic binary directory}")
mkdir -- "${2:?new work directory}"
cd "$2"
r=$d/experiments/reuse
gzip -dc "$r/sources.tsv.gz" >seed
bash "$r/reduce.sh" "$bin" "$d/results/last.txt" seed small
gzip -dc "$here"/{A,B,C,D}.tsv.gz >cross
cat small/evidence >>cross
for group in A B C D;do
    gzip -dc "$here/$group.tsv.gz" |"$bin/check"
done >checked
"$bin/check" <small/evidence >>checked
awk '{n+=$3}END{print "input",NR,n;if(NR!=2695 || n!=2493104)exit 1}' checked
bash "$r/reduce.sh" "$bin" "$d/results/last.txt" cross synthesis
repo=$d/../..
"${CXX:-g++}" -std=c++20 -O3 -I"$repo" "$repo/bench/cluster/critical/campaign/audit.cpp" -o audit
./audit <synthesis/evidence |cmp - synthesis/verified
awk '{n+=$3; if(length($1)==37 && $2==1)b++
      if(length($1)==41 && $2==1)w++
      if(length($1)==41 && $2==-1)l++}
    END{if(NR!=1712 || n!=1637318 || b!=204 || w!=1300 || l!=208)exit 1}' synthesis/verified
[[ $(wc -l <synthesis/representatives) == 1273 ]]
# Independently check the two supplementary books, which may overlap.
for src in mine fourteen;do
    gzip -dc "$here/$src.tsv.gz" >"$src"
    "$bin/check" <"$src" >"$src.sign"
    ./audit <"$src" |cmp - "$src.sign"
done
awk '{n+=$3}END{if(NR!=191 || n!=58853)exit 1}' mine.sign
awk '$2!=1{exit 1}END{if(NR!=14)exit 1}' fourteen.sign
cut -c1-53 "$here/five.keys" |sort -u >root
[[ $(wc -l <root) == 1 ]]
"$bin/frontier" root |awk -F'\t' 'length($1)==57{print $1}' |sort >legal
cat <(cut -f1 fourteen.sign) "$here/five.keys" |sort |cmp - legal
"$bin/check" --positions <"$here/five.keys" |cmp - <(cut -f1,2 "$here/hub-hints.tsv")
echo PASS
