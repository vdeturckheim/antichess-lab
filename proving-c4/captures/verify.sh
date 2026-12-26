#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
cd "$(dirname "$0")/../.."
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
tar -xzf proving-c4/captures/rook.tar.gz -C "$d"
c++ -std=c++23 -O3 bench/frontier/expand.cpp -o "$d/expand"
c++ -std=c++23 -O3 bench/hard-search/check-dag.cpp -o "$d/check"
c++ -std=c++23 -O3 tests/replay.cpp -o "$d/replay"
advance(){
  p=$("$d/expand" <<<"$p" |awk -v m="$1" 'substr($1,length($1)-3)==m')
  test -n "$p"
}
p=$'\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
for m in c2c4 b7b5 c4b5 e7e6 b1c3 d7d5 c3d5 d8d5 d1c2 d5a2 a1a2 f8c5 \
  c2h7 c5f2 h7g7 f2e1 g7h8 e1d2 h8g8 d2c1 g8e8 c1b2 a2b2 a7a5 e8e6 f7e6 e2e4 a5a4 b2b3 a4b3 b5b6 c7b6 f1a6;do
  advance "$m"
done
base=$p
advance c8a6
awk 'BEGIN{
  split("g1e2 a6e2 h1f1 e2f1 h2h3 f1g2 e4e5 g2h3",m)
  for(i=1;i<=8;i++)
    printf "{\"outcome\":\"%s\",\"children\":[{\"move\":\"%s\",\"proof\":",i%2?"win":"loss",m[i]
  printf "{\"outcome\":\"win\",\"children\":[]}"
  for(i=1;i<=8;i++)printf "}]}"
  print ""
}' >"$d/bishop"
test "$("$d/replay" "$(cut -f2 <<<"$p")" "$d/bishop")" = win,9
echo '17...Bxa6 White wins in four moves'
p=$base
advance a8a6
"$d/expand" <<<"$p" >"$d/plans"
test "$(wc -l <"$d/plans")" = 8
while IFS=$'\t' read -r key fen; do
  first=${key: -4}
  p=$key$'\t'$fen
  if [[ $first == g1f3 ]];then
    advance e6e5
    test "$("$d/check" "$(cut -f2 <<<"$p")" "$d/Nf3-e5.dag")" = loss,12,12,5,11,2
    continue
  fi
  advance b3b2
  "$d/expand" <<<"$p" >"$d/moves"
  while IFS=$'\t' read -r k f; do
    file=$first-${k: -4}.dag
    if [[ -f $d/$file ]];then
      result=$("$d/check" "$f" "$d/$file")
      [[ $result == win,* ]]
      echo "$file,$result"
    else
      echo "$first ${k: -4}" >>"$d/open"
    fi
  done <"$d/moves"
done <"$d/plans" |sort >"$d/actual"
cmp "$d/checked.csv" "$d/actual"
awk -F, '{s+=$3} END{if(NR!=55||s!=356487)exit 1;print NR,"Black wins after ...b2,",s,"expanded nodes"}' "$d/actual"
sort "$d/open" |diff -u proving-c4/captures/open.txt -

tar -xzf proving-c4/captures/e5.tar.gz -C "$d"
p=$base
advance a8a6
rook=$p
advance e4e5
[[ $(head -1 "$d/e5fall.dag") == b3b2 ]]
test "$("$d/check" "$(cut -f2 <<<"$p")" "$d/e5fall.dag")" = win,286396868,172929,86889,108,47
advance b3b2
advance h2h4
advance b6b5
common=$(cut -f2 <<<"$p")
p=$rook
advance h2h4
advance b3b2
advance e4e5
[[ $(head -1 "$d/trans.dag") == b6b5 ]]
test "$("$d/check" "$(cut -f2 <<<"$p")" "$d/trans.dag")" = win,286365248,164927,82980,106,47
advance b6b5
test "$(cut -f2 <<<"$p")" = "$common"
echo '18.e5 and 18.h4 b2 19.e5 both lose'
