#!/usr/bin/env bash
set -euo pipefail
here=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"
c++ -O3 -std=c++20 -I"$here/../../../.." "$here/last.cpp" -o last
# Scheduling fixtures. Two parents each have two captures. The remaining
# move from either side of b2 reaches the same registered FEN.
a='7n/8/8/8/8/8/pp6/RR6 w - - 0 1'
b='7n/8/8/8/8/8/ppR5/R7 w - - 0 1'
c='7n/8/8/8/8/8/pR6/R7 b - - 0 1'
status(){
    printf 'xa2a3\t%s\t1\t2\t0\t\t%s\n' "$1" "$a"
    printf 'xa2a3b1b2\t%s\t2\t2\t0\t\t%s\n' "$2" "$c"
    printf 'xb2b3\t%s\t1\t2\t0\t\t%s\n' "$1" "$b"
}
status 0 0 >status
cut -f1,7 status >todo
touch tried
LEVERAGE_EDGES=edges LEVERAGE_REPORT=1 ./last status todo tried 384 96 >report
test "$(wc -l <edges)" -eq 2
test "$(wc -l <report)" -eq 1
test "$(cut -f4 report)" = 2
printf 'xa2a3b1b2\t%s\n' "$c" >expected
./last status todo tried 384 96 >actual
cmp expected actual
./last --audit status edges | grep -Fx 'targets 1 resolved 0 parents 2 closed 0 consistent 0'
printf 'xa2a3b1b2,loss,3\n' >accepted
status 1 -1 >resolved
./last --audit resolved edges accepted | grep -Fx 'targets 1 resolved 1 parents 2 closed 2 consistent 2'
./last --audit resolved report accepted | grep -Fx 'targets 1 resolved 1 parents 1 closed 1 consistent 1'
printf 'xa2a3b1b2\n' >tried
rc=0
./last status todo tried 384 96 >actual || rc=$?
[[ $rc == 4 && ! -s actual ]]
: >tried
# A transposition must include both clocks; registration by path alone fails.
for fields in '1 1' '0 2';do
    c="7n/8/8/8/8/8/pR6/R7 b - - $fields"
    status 0 0 >status
    cut -f1,7 status >todo
    rc=0
    ./last status todo tried 384 96 >actual || rc=$?
    [[ $rc == 4 && ! -s actual ]]
    if ./last --audit status edges accepted;then exit 1;fi
done
# Test the seed scan independently of the scheduler's open-count field.
# Initially the second capture is unregistered, then a win for Black.
c='7n/8/8/8/8/8/pR6/R7 b - - 0 1'
status 0 0 >status
printf 'xa2a3\t%s\n' "$a" >seeds
c++ -O3 -std=c++20 -I"$here/../../../.." "$here/seed.cpp" -o seedreach
./seedreach status seeds >missing
test ! -s missing
printf 'xa2a3a1a2\t1\t-1\t0\t7\t\t7n/8/8/8/8/8/Rp6/1R6 b - - 0 1\n' >>status
REACH_COST=1 ./seedreach status seeds >plans
[[ $(wc -l <plans) == 2 ]]
cut -f1,3-7 plans | sort >got
printf 'xa2a3b1b2\t-1\txa2a3\t1\txa2a3b1b2\t1\nxa2a3b1b2\t1\txa2a3\t-1\txa2a3b1b2\t8\n' | sort |cmp - got
# Changing the only covered sibling to a loss must invalidate both plans.
sed 's/xa2a3a1a2\t1\t/xa2a3a1a2\t-1\t/' status >conflict
./seedreach conflict seeds >none
test ! -s none
echo PASS
