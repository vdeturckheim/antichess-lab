#!/usr/bin/env bash
# Run from the repository root on a GB10 with libcrypto.so.3.
# Use an immutable worker snapshot. Only journaled proofs enter the comparison.
set -euo pipefail
p=bench/c4gpu/early
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/trees"
cp "$1"/{seed,all.tsv} "$tmp/"
cp "$1/trees/certificates.tsv" "$tmp/trees/"
if [[ -n ${2:-} ]];then
  cp "$2" "$tmp/previous.cpp"
else
  git show 9024dfe:"$p/lift.cpp" >"$tmp/previous.cpp"
fi
flags=(-O3 -mcpu=native -std=c++20 -DLIFT_MEMO -I. -I"$p")
g++ "${flags[@]}" "$tmp/previous.cpp" -l:libcrypto.so.3 -o "$tmp/previous"
g++ "${flags[@]}" -fopenmp "$p/lift.cpp" -l:libcrypto.so.3 -o "$tmp/linked"
cd "$tmp"
for bin in previous linked;do
  for pass in cold warm;do
    /usr/bin/time -f "$bin $pass %e %M" "./$bin" trees out seed <all.tsv
  done
  if [[ $bin == previous ]];then
    mv out reference
  else
    diff -qr --exclude=lift.memo reference out
  fi
done
