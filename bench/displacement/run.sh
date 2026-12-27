#!/usr/bin/env bash
# Run from the repository root. All work files, including the index, stay local.
set -euo pipefail
export LC_ALL=C
src="$PWD/bench/displacement"
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
bash "$src/build.sh" "$d"
cd "$d"
zstdcat "$src/positions.tar.zst" | tar -xf -
c++ -O3 -std=c++23 "$src/meet.cpp" -o meet
./meet <freeze/test | diff -u "$src/routes.tsv" -
for file in "$src"/wins/*.dag;do
  id=$(basename "$file" .dag)
  fen=$(awk -F '\t' -v id="$id" '$1==id{print $2}' freeze/test)
  stats=$(./check "$fen" "$file")
  grep -Fxq "$id $stats" <(awk -F, '$1=="lifted"&&$8==1{print $2,"win,"$9","$10","$11","$12","$13}' "$src/hard.csv")
done
for i in 0 1 2 3 4; do
  ./test "$i" displace/in displace/queries "$i" >"$i.txt"
  diff -u "$src/mode$i.txt" "$i.txt"
  # Independent executable. Verify each final stream at its own quiet clock.
  awk 'NR==FNR{won[$1]=1;next}won[$1]' "$i.txt" displace/queries |
  while read -r id fen; do
    ./check "$fen" "$i/$id.dag" >"$i/$id.check"
    grep -q '^win,' "$i/$id.check"
  done
  wc -l "$i"/*.check | tail -1
done
