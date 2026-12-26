#!/usr/bin/env bash
# Rebuild the line from the initial position and check all 22 children.
set -euo pipefail
export LC_ALL=C
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
r=bench/c4root
old=bench/openhunt/results0
c++ -O3 -std=c++23 bench/frontier/expand.cpp -o "$d/expand"
c++ -O3 -std=c++23 tests/replay.cpp -o "$d/replay"
c++ -O3 -std=c++23 bench/hard-search/check-dag.cpp -o "$d/dag"
tar -zxf "$old/proofs.tar.gz" -C "$d" four
p=$'\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
for move in c2c4 b7b5 c4b5 d7d6;do
  "$d/expand" <<<"$p" >"$d/all"
  if [[ $move == c4b5 ]];then test "$(wc -l <"$d/all")" = 1;fi
  p=$(awk -v m="$move" 'substr($1,length($1)-3)==m' "$d/all")
  test -n "$p"
done
"$d/expand" <<<"$p" >"$d/moves"
test "$(wc -l <"$d/moves")" = 22
gzip -dc "$r/f3.json.gz" >"$d/f3.json"
: >"$d/retries"
while IFS=$'\t' read -r key fen;do
  row=$(awk -F'\t' -v key="$key" '{gsub(" ","",$4)} $2=="black"&&$4==key{print $1,$3}' "$old/certificates.tsv")
  if [[ -n $row ]];then
    read -r file n <<<"$row"
    result=$("$d/dag" "$fen" "$d/$file"|cut -d, -f1,2)
    test "$result" = "win,$n"
  else
    printf '%s\t%s\n' "$key" "$fen" >>"$d/retries"
    result=unknown
    if [[ $key == *f2f3 ]];then
      result=$("$d/replay" "$fen" "$d/f3.json")
      test "$result" = win,480713
    fi
  fi
  echo "${key: -4},$result"
done <"$d/moves" |tee "$d/results"
cmp "$r/d6.tsv" "$d/retries"
awk -F, '$2=="win"{n++;s+=$3}END{if(n!=12||NR!=22)exit 1;print n,"Black wins,",NR-n,"unknown,",s,"expanded nodes"}' "$d/results"
