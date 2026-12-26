#!/usr/bin/env bash
set -euo pipefail
r=bench/c4root/${1:-plus}
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
c++ -O3 -std=c++23 tests/replay.cpp -o "$d/check"
c++ -O3 -std=c++23 bench/frontier/expand.cpp -o "$d/expand"
printf '\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1\n'|"$d/expand"|grep ^c2c4 |"$d/expand" >"$d/replies"
test "$(wc -l <"$d/replies")" = 20
while IFS=$'\t' read -r key fen;do
  if [[ -s $r/$key.json.gz ]];then
    gzip -dc "$r/$key.json.gz" >"$d/strategy"
    result=$("$d/check" "$fen" "$d/strategy")
    [[ $result == win,* ]]
    echo "$key,$result"
  fi
done <"$d/replies" |tee "$d/results"
cmp "$d/results" "$r/verified"
test -s "$d/results"
