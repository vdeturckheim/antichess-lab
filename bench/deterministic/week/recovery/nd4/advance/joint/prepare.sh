#!/usr/bin/env bash
# One opening strategy with an independently enumerated boundary at 2.d4.
set -euo pipefail
export LC_ALL=C
unset REPAIR_EXPORT PRIOR_GRAPH NOMINATIONS
[[ $# == 2 ]]
d=$(cd "$(dirname "$0")" && pwd)
p=$(cd "$d/.." && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$p/bxa6/replay.sh" "$w" outer
bash "$p/d4share/replay.sh" "$w" shared
bash "$p/d4share/gpu/replay.sh" "$w" shared gpu
bash "$p/d4share/next/replay.sh" "$w" shared gpu next
cat outer/support next/alternative/frontier >known
[[ $(head -1 outer/open) == xc2c4b8c6d2d4c6d4d1d4g7g5c1g5 ]]
{ tail -n+2 outer/open;cat next/alternative/gaps; } >open
cmp "$d/open" open
"$w/check" <known >sign
"$w/bits" <known|cmp - sign
"${CXX:-g++}" -std=c++23 -O3 -I"$d/../../../../../../.." "$d/audit.cpp" -o audit
./audit known open >requests
cmp requests "$d/requests"
awk '{print $1,0}' sign open >combined
"$w/book" proof.db add <known
PRIOR_GRAPH=$PWD/combined "$w/repair" proof.db xc2c4b8c6d2d4 black 0 1 16 1 replay
sort open|cmp - <(sort replay/gaps)
"$w/check" --positions <replay/gaps >positions
awk -F '\t' '!seen[$2]++{print $1}' positions >queue
cmp "$d/queue" queue
awk '{board[$2 FS $3 FS $4 FS $5]++}END{if(NR!=177||length(board)!=72)exit 1}' positions
[[ $(wc -l <queue) == 74 && $(wc -l <sign) == 1663 ]]
sed '1d' known >damaged
if ./audit damaged open >bad 2>error;then exit 1;fi
cat open open >duplicate
if ./audit known duplicate >bad 2>error;then exit 1;fi
echo "OPEN 1663 verified siblings, 177 histories, 72 boards, 74 FENs"
touch COMPLETE
