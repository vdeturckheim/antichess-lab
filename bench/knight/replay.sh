#!/usr/bin/env bash
set -euo pipefail
d=build/knight
s=bench/knight
in=${1:-$s/results}
start='rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w - - 0 1'
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
if [[ ! -x "$d/check" ]];then "$s/white-dag.sh";fi
tar -xzf "$in/proofs.tar.gz" -C "$tmp"
n=0
while IFS=$'\t' read -r file side nodes prefix;do
  fen=$(build/paths fen "$start" $prefix)
  check=build/replay
  if [[ "$file" == *.dag ]];then
    check=build/check-dag
    if [[ $side == white ]];then check="$d/check";fi
  fi
  expected=loss
  if [[ $side == white && $fen == *' w '* ]] || [[ $side == black && $fen == *' b '* ]];then expected=win;fi
  result=$("$check" "$fen" "$tmp/$file"|cut -d, -f1-2)
  [[ $result == "$expected,$nodes" ]] || { echo "failed $file" >&2;exit 1; }
  n=$((n+1))
done <"$in/certificates.tsv"
echo "$n verified"
