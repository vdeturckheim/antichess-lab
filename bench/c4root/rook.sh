#!/usr/bin/env bash
set -euo pipefail
d=build/c4root
r=bench/c4root
mkdir -p "$d"
c++ -O3 -std=c++23 "$r/ending.cpp" -o "$d/ending"
c++ -O3 -std=c++23 bench/frontier/expand.cpp -o "$d/expand"
c++ -O3 -std=c++23 tests/replay.cpp -o "$d/check"
p=$(cat bench/swiss/bc5.tsv)
for m in c2h7 c5f2 a2a7 a8a7 h7g7 f2g1 h1g1 h8h2 g7g8 h2g2 g8e8 g2g1 e8c8 g1f1 c8b8 f1e1 b8a7 e1c1 a7c7 c1c7 b5b6;do
  p=$("$d/expand" <<<"$p"|awk -v m="$m" 'substr($1,length($1)-3)==m')
  test -n "$p"
done
"$d/expand" <<<"$p" >"$d/b6"
test "$(wc -l <"$d/b6")" = 14
for i in 2 3 5 7 9 11 13;do
  fen=$(sed -n "${i}p" "$d/b6"|cut -f2)
  proof="$d/end$i.json"
  if ((i==13));then
    gzip -dc "$r/f6.json.gz" >"$proof"
  else
    rm -f "$proof"
    "$d/ending" 16 10000000 0 26 "$proof" <<<"$fen" 2>"$d/end$i.log"
  fi
  result=$("$d/check" "$fen" "$proof")
  [[ $result == win,* ]]
  echo "$i,$result"
done
