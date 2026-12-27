#!/usr/bin/env bash
# Run from the repository root on Linux with libcrypto.so.3
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
for mode in plain cached mapped; do
  flags=()
  if [[ $mode != plain ]]; then flags=(-DLIFT_MEMO -l:libcrypto.so.3); fi
  if [[ $mode == mapped ]];then flags+=(-DLIFT_MAPPED);fi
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

# Repair a torn tail before appending a loose proof. The joined tree must
# immediately read the new record, then read it from the mapping on restart.
sed -i '2s/1 1$/0 1/' all.tsv
rm -rf joined
printf 'xb2c3\t{"outcome":"win","children":[]}\npartial' >trees/certificates.tsv
printf '{"outcome":"win","children":[]}\n' >trees/xb2c3.json
./mapped trees joined seed <all.tsv
test ! -e trees/xb2c3.json
test "$(wc -l <trees/certificates.tsv)" -eq 2
! grep -q partial trees/certificates.tsv
diff -qr --exclude=lift.memo reference joined
./mapped trees joined seed <all.tsv 2>log
grep -F 'memo hits 1 replays 0' log
diff -qr --exclude=lift.memo reference joined
sed -i '2s/win/loss/' trees/certificates.tsv
if ./mapped trees joined seed <all.tsv;then exit 1;else test "$?" = 2;fi
