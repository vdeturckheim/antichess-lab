#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
for file in human/forced bench/frontier/expand tests/replay;do
  c++ -O3 -std=c++23 "$file.cpp" -o "$d/${file##*/}"
done
"$d/forced" |diff -u human/forced.csv -
"$d/forced" white >"$d/white.csv"
diff -u human/white.csv "$d/white.csv"
printf '\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1\n' |
  "$d/expand" | "$d/expand" >"$d/all"
awk -F, '$3==1{print $1,$5}' "$d/white.csv" >"$d/lines"
test "$(wc -l < "$d/lines")" = 11
while read -r key line;do
  fen=$(awk -F'\t' -v k="$key" '$1==k{print $2}' "$d/all")
  awk -v line="$line" 'BEGIN{
    n=length(line)/4
    for(i=0;i<n;i++)
      printf "{\"outcome\":\"%s\",\"children\":[{\"move\":\"%s\",\"proof\":",i%2?"loss":"win",substr(line,i*4+1,4)
    printf "{\"outcome\":\"win\",\"children\":[]}"
    for(i=0;i<n;i++)printf "}]}"
    print ""
  }' >"$d/proof"
  result=$("$d/replay" "$fen" "$d/proof")
  [[ $result == win,* ]]
  echo "$key,$result"
done <"$d/lines"
