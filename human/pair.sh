#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
for file in bench/frontier/expand tests/replay human/paired human/study;do
  c++ -std=c++23 -O3 "$file.cpp" -o "$d/${file##*/}"
done
printf '\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1\n' |
  "$d/expand" | grep '^e2e3' | "$d/expand" | grep -E '^e2e3d7d[56]' >"$d/start"
test "$(wc -l <"$d/start")" = 2
cut -f2 "$d/start" | "$d/paired" >"$d/answer"
awk '$2!=$3{exit 1}{print $1,$2}END{if(NR!=16)exit 1}' "$d/answer" | cmp - human/line.txt
# A single child per Black node passes replay only when that move is forced.
awk '{
  printf "{\"outcome\":\"win\",\"children\":[{\"move\":\"%s\",\"proof\":",$1
  printf "{\"outcome\":\"loss\",\"children\":[{\"move\":\"%s\",\"proof\":",$2
}
END{
  printf "{\"outcome\":\"win\",\"children\":[]}"
  for(i=0;i<32;i++)printf "}]}"
  print ""
}' human/line.txt >"$d/tree"
while IFS=$'\t' read -r key fen;do
  test "$("$d/replay" "$fen" "$d/tree")" = win,33
  echo "$key,win,33"
done < "$d/start"
if [[ ${1:-} == drill ]];then
  DRILL=1 "$d/study" "$(head -1 "$d/start"|cut -f2)" "$d/tree"
fi
