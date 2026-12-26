#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
r=bench/fourpaths/puzzle
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
c++ -std=c++23 -O3 tests/replay.cpp -o "$tmp/replay"
c++ -std=c++23 -O3 bench/frontier/expand.cpp -o "$tmp/expand"
tar -C "$tmp" -xzf "$r/refutations.tar.gz"
IFS=$'\t' read -r key fen <"$r/root.tsv"
for route in "$key" "${key/c2c3d4c3/c2c4d4c3}";do
position=$'\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
for ((i=4;i<=${#key};i+=4));do
  position=$("$tmp/expand" <<<"$position" | awk -v k="${route:0:i}" '$1==k')
  test -n "$position"
done
test "${position#*$'\t'}" = "$fen"
done
"$tmp/expand" <"$r/root.tsv" |cut -c73- |sort >"$tmp/moves"
test "$(wc -l <"$tmp/moves")" = 31
{ cut -f1 "$r/index.tsv";echo h2h6; } |sort |cmp - <(cut -f1 "$tmp/moves")
for tree in win min;do
 grep -q '^{"outcome":"win","children":\[{"move":"h2h6"' "$r/$tree.json"
 test "$("$tmp/replay" "$fen" "$r/$tree.json")" = win,23
done
while IFS=$'\t' read -r move file;do
  child=$(awk -F'\t' -v m="$move" '$1==m{print $2}' "$tmp/moves")
  "$tmp/replay" "$child" "$tmp/$file"
done <"$r/index.tsv" >"$tmp/tally"
awk -F, '$1!="win"{exit 1}{n+=$2}END{if(NR!=30||n!=4520)exit 1;print NR,"refutations,",n,"nodes"}' "$tmp/tally"
