#!/usr/bin/env bash
set -euo pipefail
f=bench/frontier/b43
d=build/b43
mkdir -p "$d"
c++ -O3 -std=c++23 bench/hard-search/check-dag.cpp -o "$d/check"
c++ -O3 -std=c++23 tests/replay.cpp -o "$d/replay"
for n in 14 15 17 18 23;do
 sed -n "$((n-13))p" "$f/roots.tsv" >"$d/fix$n.tsv"
 fen=$(cut -f2 "$d/fix$n.tsv")
 if [[ -s $f/proofs/$n.dag.gz ]];then
   gzip -dc "$f/proofs/$n.dag.gz" >"$d/check.dag"
   record=$("$d/check" "$fen" "$d/check.dag")
   grep -Fx "$n,$record" "$f/strategies.csv"
 else
   gzip -dc "$f/proofs/$n.json.gz" >"$d/check.json"
   record=$("$d/replay" "$fen" "$d/check.json")
   if [[ $n == 17 ]];then test "$record" = win,280;else test "$record" = win,339;fi
   echo "$n,$record"
 fi
done
tmp=$(mktemp -d "$d/check.XXXXXXXX")
trap 'rm -rf "$tmp"' EXIT
tar -xzf "$f/proofs/first.tar.gz" -C "$tmp"
awk -F, '$1=="b43p"&&$3=="win"{print $2,$4}' "$f/trials.csv" >"$tmp/expected"
while read -r n size;do
 fen=$(sed -n "${n}p" "$f/input.tsv"|cut -f2)
 test "$("$d/replay" "$fen" "$tmp/$n.json")" = "win,$size"
done <"$tmp/expected"
test "$(wc -l <"$tmp/expected")" -eq 229
