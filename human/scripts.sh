#!/usr/bin/env bash
# Score every common forced line from the two White roots.
set -euo pipefail
cd "$(dirname "$0")/.."
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
for file in bench/frontier/expand human/paired human/study;do
  c++ -std=c++23 -O3 "$file.cpp" -o "$d/${file##*/}"
done
printf '\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1\n' |
  "$d/expand" | grep '^e2e3' | "$d/expand" | grep -E '^e2e3d7d[56]' |sort >"$d/start"
test "$(wc -l <"$d/start")" = 2
cut -f2 "$d/start" | "$d/paired" --all >"$d/lines"
echo 'd5_decisions,d6_decisions,script'
while read -r line;do
  awk -v line="$line" 'BEGIN{
    for(i=0;i<32;i++)
      printf "{\"outcome\":\"%s\",\"children\":[{\"move\":\"%s\",\"proof\":",i%2?"loss":"win",substr(line,i*4+1,4)
    printf "{\"outcome\":\"win\",\"children\":[]}"
    for(i=0;i<32;i++)printf "}]}"
    print ""
  }' >"$d/tree"
  while IFS=$'\t' read -r key fen;do
    n=$("$d/study" "$fen" "$d/tree"|cut -d, -f4)
    printf '%s,' "$n"
  done <"$d/start"
  echo "$line"
done <"$d/lines"
