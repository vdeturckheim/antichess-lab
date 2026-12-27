#!/usr/bin/env bash
# Run on a Linux GB10 with sufficient headroom for an isolated comparison.
# Arguments: original local worker and a new private scratch directory.
set -euo pipefail
ulimit -c 0
export OMP_THREAD_LIMIT=4 LC_ALL=C
worker=$(realpath "${1:?worker}")
p=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$p/../../../.." && pwd)
mkdir "${2:?new comparison directory}"
cd "$2"
nice -n 12 g++ -std=c++20 -O3 -mcpu=native -fopenmp -I"$repo" -I"$p/.." \
    -DLIFT_MEMO -DLIFT_MAPPED "$p/lift-fast.cpp" -l:libcrypto.so.3 -o fast
mkdir trees joined
cp "$worker"/{seed,lift.base} .
cp "$worker/trees-joined/lift.memo" joined/
files=("$worker/trees/certificates.tsv" "$worker/all.tsv")
for i in {1..6};do
  stat -c '%s %y' "${files[@]}" >before
  nice -n 12 cp "${files[0]}" trees/
  cp "${files[1]}" .
  stat -c '%s %y' "${files[@]}" >after
  if cmp -s before after;then touch stable;break;fi
done
test -e stable || exit 75
run(){
  /usr/bin/time -a -o times -f "$1 %e %M" nice -n 12 "./$1" trees joined seed <all.tsv 2>>log
}
run lift.base
mv joined ref
run fast
diff -qr --exclude=lift.memo ref joined >diff
run fast
diff -qr --exclude=lift.memo ref joined >>diff
mv joined candidate
mv ref joined
run lift.base
diff -qr --exclude=lift.memo joined candidate >>diff
cat times
tail -4 log
touch passed
