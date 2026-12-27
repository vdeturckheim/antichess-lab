#!/usr/bin/env bash
set -euo pipefail
p=$(cd "$(dirname "$0")" && pwd)
repo=${REPO_ROOT:-$(cd "$p/../../../.." && pwd)}
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
"${CXX:-g++}" -std=c++20 -O3 -I"$repo" "$p/overlap.cpp" -o overlap
f='8/8/8/3Pp3/8/8/8/8'
printf 'x\t%s w - e6 0 1\ny\t%s w - e6 0 1\nz\t%s w - - 0 1\n' "$f" "$f" "$f" >A
printf 'x\t%s w - e6 0 2\n' "$f" >B
printf 'x\t%s w - e6 12 2\n' "$f" >C
printf 'x\t%s w - e6 0 1\ny\t%s b - - 0 1\n' "$f" "$f" >D
./overlap A B C D >got
cat >expected <<'CSV'
identity,rows,memberships,unique,shared,redundant,AB,AC,AD,BC,BD,CD
fen,7,6,5,1,1,0,0,1,0,0,0
clock,7,6,4,1,2,1,0,1,0,1,0
board,7,6,3,1,3,1,1,1,1,1,1
CSV
cmp got expected
echo broken >A
if ./overlap A B C D;then exit 1;fi
echo 'Offline overlap fixtures passed.'
