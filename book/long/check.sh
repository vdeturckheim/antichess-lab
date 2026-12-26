#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
c++ -std=c++23 -O3 book/long/replay.cpp -o "$tmp/replay"
c++ -std=c++23 -O3 bench/hard-search/check-dag.cpp -o "$tmp/black"
CHECK_ONLY=1 bash bench/fairy/white.sh "$tmp/white"
cd book/long
"$tmp/replay" 4WwGJMUo-{21,34} udpknRWV-{12,14,28,34} z7NRRCjV-{31,33,38} \
  lY9L36vI-{28,39} C3a6Awp0-{33,35} <games.txt >"$tmp/play" 2>"$tmp/choices"
diff -u <(sort choices) <(sort "$tmp/choices")
while read -r id side result; do
  fen=$(awk -F '\t' -v id="$id" '$1==id{print $2}' choices)
  test -n "$fen"
  case "$side" in
    white) checker="$tmp/white/check";;
    black) checker="$tmp/black";;
    *) exit 1;;
  esac
  actual=$("$checker" "$fen" "proofs/$id.$side.dag")
  test "$result" = "$actual" || { echo "$id mismatch $actual"; exit 1; }
  echo "$id $side $actual"
done <proofs/results
diff <(cut -d' ' -f1 proofs/results | sort) <(comm -23 <(cut -f1 choices |sort) <(sort unresolved))
