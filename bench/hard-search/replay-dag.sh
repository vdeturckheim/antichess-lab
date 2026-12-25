#!/usr/bin/env bash
# Verify every compact proof in this directory, without a search build.
set -euo pipefail
export LC_ALL=C
s=bench/hard-search
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
c++ -std=c++23 -O3 "$s/paths.cpp" -o "$work/paths"
c++ -std=c++23 -O3 "$s/check-dag.cpp" -o "$work/check"
files=("$s"/proofs/b4-*.dag.gz)
if (($#));then
  files=()
  for key in "$@";do
    [[ $key =~ ^[a-z0-9-]+$ && -f $s/proofs/b4-$key.dag.gz ]] || {
      echo "Unknown strategy $key" >&2
      exit 1
    }
    files+=("$s/proofs/b4-$key.dag.gz")
  done
fi
echo 'file,outcome,expanded,states,black_choices,height,max_quiet'
for file in "${files[@]}";do
  name=${file##*/}
  key=${name#b4-}
  key=${key%.dag.gz}
  case "$key" in
    stagegraph[12])
      read -r row line < <(sed -n "${key#stagegraph}p" "$s/dag-stress.lines")
      read -r -a path <<<"$line";;
    ba3-d3) row=5;path=(c7c5 b4c5 a7a5 c5c6 b8c6 c1a3 a5a4 a3e7 g8e7 d2d3);;
    ba3-qd7) row=5;path=(c7c5 b4c5 a7a5 c5c6 b8c6 c1a3 a5a4 a3e7 g8e7 d2d4 c6d4 d1d4 d8a5 d4d7);;
    whole|whole-*) row=5;path=();;
    *) row=5;path=(c7c5 b4c5 a7a5 c5c6 b8c6 "$key");;
  esac
  fen=$("$work/paths" fen "$(sed -n "${row}p" tests/harder.fen)" "${path[@]}")
  gzip -dc "$file" >"$work/input"
  printf '%s,' "$name"
  "$work/check" "$fen" "$work/input"
done
