#!/usr/bin/env bash
# Use the decoded 11 children from armsprint/g5/rd8/assemble.sh.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: compare.sh WHITE_BIN RD8_REBUILT NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(realpath "$d/../../..")
v=$(realpath "$1")
base=$(realpath "$2")
mkdir -- "$3"
cd "$3"
unset JOIN_SELECT JOIN_COUNTER JOIN_SKIP JOIN_REOPEN
root=$(head -1 "$week/armsprint/g5/rxb1/roots")
g++ -std=c++23 -O3 -march=native -I"$week/../../.." "$d/stitch.cpp" -o stitch
mkdir new
[[ $(wc -l <"$base/manifest") == 11 ]]
/usr/bin/time -f '%e %U %M %x' -o fast.time nice -n14 ./stitch white "$root" "$base/manifest" "$base/children" >new/1.dag 2>fast.log
printf '%s\t1\n' "$root" >manifest
"$v/verify" new <manifest >sign &
pid=$!
"$v/verifybits" new <manifest >bits
wait "$pid"
cmp sign bits
cmp sign "$d/eleven/sign"
/usr/bin/time -f '%e %U %M %x' -o orig.time nice -n14 "$v/join" "$root" /dev/null /dev/null old "$base/manifest" "$base/children" >holes 2>orig.log
[[ ! -s holes ]]
cmp old/1.dag new/1.dag
sha256sum -c "$d/eleven/sha256"
cat fast.time orig.time
