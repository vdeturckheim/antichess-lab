#!/usr/bin/env bash
# Replay the archived sample without a GPU.
set -euo pipefail
src=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)
root=${ROOT:-$(cd "$src/../../.." && pwd)}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
"${CXX:-c++}" -O3 -std=c++23 "$root/bench/hard-search/check-dag.cpp" -o "$tmp/check"
count=0
while IFS=$'\t' read -r id expected codes;do
  fen=$(awk -v id="$id" '$1==id{sub(/^[0-9]+ /,"");print;exit}' "$src/sample.txt")
  printf '%s\n' "$codes" | tr ',' '\n' > "$tmp/proof"
  actual=$("$tmp/check" "$fen" "$tmp/proof")
  test "$expected" = "$actual"
  [[ "$fen" == *' b '* && "$actual" == win,* || "$fen" == *' w '* && "$actual" == loss,* ]]
  count=$((count+1))
done < "$src/sample.tsv"
echo "$count Black wins replayed"
