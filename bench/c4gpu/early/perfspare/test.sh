#!/usr/bin/env bash
# Exact ordered differential tests for standard selection and the optional
# --open path/FEN filter on the canonical seven-column lift output.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
flags=(-std=c++20 -O3 -ffp-contract=off)
if [[ $(uname -m) == aarch64 ]];then flags+=(-mcpu=native);fi
if [[ ${SANITIZE:-0} == 1 ]];then flags+=(-O1 -fsanitize=address,undefined -fno-omit-frame-pointer);fi
cd "$tmp"
"${CXX:-g++}" "${flags[@]}" "$p/../spare.cpp" -o ref
"${CXX:-g++}" "${flags[@]}" "$p/spare-fast.cpp" -o fast
: >empty
select_test() {
    ./ref "$@" >expected
    ./fast "$@" >actual
    cmp expected actual
}
open_test() {
    awk -F'\t' 'FILENAME==ARGV[1]{f[$1]=$2;next}
         $2==0 && ($1 in f) && f[$1]==$7 {print $1}' "$1" "$2" >expected
    ./fast --open "$1" "$2" >actual
    cmp expected actual
}
# Repeated paths with disagreeing FENs, identical FENs under different paths,
# repeated estimates, late exclusions, cost ties, exact clock and ep fields.
awk 'BEGIN{
  for(i=1;i<=21000;i++){
    k=sprintf("x%06d",i)
    if(i%131==0)k=sprintf("%0217d",i)
    side=(i%2==0?"w":"b")
    fen="8/8/8/3Pp3/8/8/8/8 "side" - - "int(i/4)%90" 42"
    other="8/8/8/3Pp3/8/8/8/8 "side" - e6 0 42"
    print k"\t"fen >"todo"
    if(i%13==0)print k"\t"other >"todo"
    if(i%19==0)print k >"tried"
    print k,4,12,180000,0 >"est"
    if(i%7==0)print k,8,2,2000,0 >"est"
    if(i%17==0)print k,2,1,180001,0 >"est"
    if(i%23==0)print k,10,15,2,-1 >"est"
    if(i%29==0)print k,0,4,7,0 >"est"
    if(i%11==0)print k,1,1,0,0 >"est"
    open=i%9
    sign=(i%5==0?-1:(i%41==0?1:0))
    s=k"\t"sign"\t"open"\t9\t10\t\t"
    print s (i%37==0?other:fen) >"status"
    if(i%73==0)print s fen >"status"
  }
}'
select_test todo status est tried
test "$(wc -l <actual)" = 64
for lim in 1 7 64 128 192 384 575 576;do
    select_test todo status est tried "$lim"
    test "$(wc -l <actual)" = "$lim"
    cp actual picks
    open_test picks status
done
open_test todo status
open_test empty status
open_test todo empty
select_test todo status est /dev/null
select_test todo status empty tried
select_test empty status est tried
select_test todo empty est tried
printf 'a\tf\nb\tg\nc\th' >small
printf 'a\t0\t1\t1\t0\t\tf\nb\t0\t1\t1\t0\t\tg\nc\t0\t1\t1\t0\t\th' >smallstatus
printf 'a +10 +2 500 0\nb 1 3 50 +0\nc  2  5  0  0' >smallest
select_test small smallstatus smallest empty
open_test small smallstatus
reject() {
    for bin in ref fast; do
        if ./"$bin" "$@" >out 2>err;then echo "unexpected success $bin";exit 1;fi
        test ! -s out
    done
}
for bad in 0 -1 577 nope 64x;do reject small smallstatus smallest empty "$bad";done
printf 'a 5 X 2 0\n' >bad
reject small smallstatus bad empty
printf 'a\t0\t7\tx\t0\t\tf\n' >bad
reject small bad smallest empty
reject missing smallstatus smallest empty
echo 'Selection, import filtering and rejection tests passed.'
