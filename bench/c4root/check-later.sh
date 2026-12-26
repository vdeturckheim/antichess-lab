#!/usr/bin/env bash
set -euo pipefail
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
r=bench/c4root/later
c++ -O3 -std=c++23 tests/replay.cpp -o "$d/check"
c++ -O3 -std=c++23 bench/frontier/expand.cpp -o "$d/expand"
verify() {
  local file=$1 expected=$2 move p
  shift 2
  p=$'\trnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
  for move in "$@";do
    "$d/expand" <<<"$p" >"$d/list"
    if [[ $move == c4b5 ]];then test "$(wc -l <"$d/list")" = 1;fi
    p=$(awk -v m="$move" 'substr($1,length($1)-3)==m' "$d/list")
    test -n "$p"
  done
  gzip -dc "$r/$file.json.gz" >"$d/tree"
  actual=$("$d/check" "$(cut -f2 <<<"$p")" "$d/tree")
  [[ $actual == "win,$expected" ]]
  echo "$file,$actual"
}
verify f5 283623 c2c4 f7f5
verify nf6 1116 c2c4 b7b5 c4b5 d7d6 d1a4 g8f6
