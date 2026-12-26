#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
tar -xzf bench/c4root/bridge/exclusions.tar.gz -C "$d"
c++ -std=c++23 -O3 bench/frontier/expand.cpp -o "$d/expand"
c++ -std=c++23 -O3 bench/hard-search/check-dag.cpp -o "$d/check"
p=$'\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
advance(){
  p=$("$d/expand" <<<"$p"|awk -v m="$1" 'substr($1,length($1)-3)==m')
  test -n "$p"
}
for m in c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5a2 a1a2 f8c5 \
  c2h7 c5f2 h7g7 f2e1 g7h8 e1d2 h8g8 d2c1 g8e8 c1b2 a2b2 a7a5 e8e6 f7e6 e2e4 a5a4 b2b3 a4b3;do
  advance "$m"
done
for n in 16 17;do
  if [[ $n == 16 ]];then keep=b5b6;else keep=f1a6;fi
  "$d/expand" <<<"$p" >"$d/list"
  test "$(wc -l <"$d/list")" = "$((n-4))"
  while IFS=$'\t' read -r k fen;do
    move=${k: -4}
    if [[ $move == "$keep" ]];then continue;fi
    result=$("$d/check" "$fen" "$d/$n-$move.dag")
    [[ $result == win,* ]]
    echo "$n,$move,$result"
  done <"$d/list" >>"$d/checked"
  advance "$keep"
  if [[ $n == 16 ]];then
    test "$("$d/expand" <<<"$p"|wc -l)" = 1
    advance c7b6
  fi
done
cmp "$d/checked" "$d/moves.csv"
awk -F, '{s+=$4}END{if(NR!=23||s!=24471)exit 1;print NR,"verified Black wins,",s,"expanded nodes"}' "$d/checked"
"$d/expand" <<<"$p" |awk '{print substr($1,length($1)-3)}' |sort >"$d/replies"
printf '%s\n' a8a6 b8a6 c8a6 |cmp - "$d/replies"
