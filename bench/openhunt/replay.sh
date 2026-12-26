#!/usr/bin/env bash
# Rebuild independent array-based checkers, then replay each row.
set -euo pipefail
export LC_ALL=C
d=$(mktemp -d)
trap 'rm -rf "$d"' EXIT
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
c++ -std=c++23 -O3 bench/hard-search/paths.cpp -o "$d/paths"
c++ -std=c++23 -O3 bench/hard-search/check-dag.cpp -o "$d/check"
c++ -std=c++23 -O3 tests/replay.cpp -o "$d/replay"
for batch in "$@";do
  mkdir -p "$d/pack"
  tar -xzf "$batch/proofs.tar.gz" -C "$d/pack"
  count=0
  while IFS=$'\t' read -r file target n prefix;do
    read -ra path <<< "$prefix"
    p=$("$d/paths" fen "$start" "${path[@]}")
    expected=loss
    if [[ $target == black && $p == *' b '* ]] ||
       [[ $target == white && $p == *' w '* ]];then expected=win;fi
    if [[ $file == *.dag ]];then
      [[ $target == black ]]
      result=$("$d/check" "$p" "$d/pack/$file" |cut -d, -f1-2)
    else
      result=$("$d/replay" "$p" "$d/pack/$file")
    fi
    [[ $result == "$expected,$n" ]] || { echo "failed $file" >&2;exit 1; }
    count=$((count+1))
  done <"$batch/certificates.tsv"
  echo "$batch $count verified"
  rm -rf "$d/pack"
done
