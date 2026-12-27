#!/usr/bin/env bash
# Run from the repository root on Linux with libcrypto.so.3
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for mode in plain cached; do
  flags=()
  if [[ $mode == cached ]]; then flags=(-DLIFT_MEMO -l:libcrypto.so.3); fi
  g++ -std=c++20 -O2 -I. bench/c4gpu/early/lift.cpp "${flags[@]}" -o "$tmp/$mode"
done
cd "$tmp"
mkdir trees
printf 'x\t8/8/8/8/8/2p5/1P6/8 w - - 0 1\n' >seed
cp seed all.tsv
printf 'xb2c3\t8/8/8/8/8/2P5/8/8 b - - 0 1\n' >>all.tsv
printf 'xb2c3\t{"outcome":"win","children":[]}\n' >trees/certificates.tsv
./plain trees joined seed <all.tsv
mv joined reference
check() {
  ./cached trees joined seed <all.tsv 2>log
  grep -F "memo hits $1 replays $2" log
}
check 0 1
diff -qr --exclude=lift.memo reference joined
check 1 0
diff -qr --exclude=lift.memo reference joined
truncate -s 8 joined/lift.memo
check 0 1
sed -i '2s/0 1$/1 1/' all.tsv
check 0 1
check 1 0
sed -i 's/win/loss/' trees/certificates.tsv
if ./cached trees joined seed <all.tsv; then exit 1; else test "$?" = 2; fi
