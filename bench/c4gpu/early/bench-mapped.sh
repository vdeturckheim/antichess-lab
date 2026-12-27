#!/usr/bin/env bash
# Linux GB10. Pass a frozen frontier directory and optionally its production lift.base.
set -euo pipefail
src=$(realpath "$1")
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
mkdir "$tmp/trees" "$tmp/joined"
cp "$src"/{seed,all.tsv} "$tmp/"
cp "$src/trees/certificates.tsv" "$tmp/trees/"
build(){
  g++ -std=c++20 -O3 -mcpu=native -fopenmp -I. -DLIFT_MEMO "$@" \
    bench/c4gpu/early/lift.cpp -l:libcrypto.so.3
}
if [[ -n ${2:-} ]];then
  cp "$2" "$tmp/control"
  if [[ -f "$src/trees-joined/lift.memo" ]];then
    cp "$src/trees-joined/lift.memo" "$tmp/joined/"
  fi
else
  build -o "$tmp/control"
fi
build -DLIFT_MAPPED -o "$tmp/mapped"
cd "$tmp"
run(){
  /usr/bin/time -f "$1 %e %M" "./$1" trees joined seed <all.tsv
}
run control
mv joined reference
run mapped
diff -qr --exclude=lift.memo reference joined
mv joined candidate
for method in mapped control control mapped;do
  dir=reference
  if [[ $method == mapped ]];then dir=candidate;fi
  mv "$dir" joined
  run "$method"
  mv joined "$dir"
done
diff -qr --exclude=lift.memo reference candidate
