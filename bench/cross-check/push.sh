#!/usr/bin/env bash
set -euo pipefail
d=build/push
r=bench/cross-check
mkdir -p "$d/proofs"
c++ -O3 -std=c++23 "$r/prefix.cpp" -o "$d/prefix"
awk -F"\t" '$2~/[a-h]2[a-h]1[nbrqk]\.uci$/ && substr($2,length($2)-8,1)==substr($2,length($2)-6,1)' build/cross-check/large.tsv >"$d/requests"
test "$(wc -l <"$d/requests")" -eq 715
for pair in "$@";do
  [[ $pair =~ ^[NBRQK]{2}$ ]]
  if [[ -f "$d/$pair.complete" ]];then continue;fi
  test "$(df -Pk .|awk 'END{print $4}')" -gt 59000000
  tmp=$(mktemp -d "$d/stage.XXXXXXXX")
  for kind in data large;do
    root=build/seven/$kind/$pair
    zstd -dq --output-dir-flat "$tmp" "$root"/*.i16.zst
    (cd "$tmp";sha256sum --check --status "../../../$root.sha256")
  done
  while IFS=$'\t' read -r key name fen;do
    [[ $pair == "$key" ]] || continue
    if "$d/prefix" "$tmp" "$fen" >"$tmp/$name" 2>"$d/$name.log";then
      mv "$tmp/$name" "$d/proofs/"
    else
      echo "no certificate $name" >&2
    fi
  done <"$d/requests"
  rm -rf "$tmp"
  touch "$d/$pair.complete"
done
