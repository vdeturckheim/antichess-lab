#!/usr/bin/env bash
# Standalone CPU test of quiet-move budgeting and full-history replay.
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
repo=$(cd "$p/../../../../.." && pwd)
w=$(realpath "$1")
dest=$(realpath -m "$2")
mkdir "$dest"
cd "$dest"
flags=(-std=c++23 -O3 -march=native -I"$repo")
if [[ -n ${SQLITE_INCLUDE:-} ]];then flags+=(-I"$SQLITE_INCLUDE");fi
"${CXX:-g++}" "${flags[@]}" "$p/layer.cpp" -l:libsqlite3.so.0 -lzstd -o layer
"$w/book" cold.db check
# The mandatory rook recapture and forced capture of the queen consume
# no quiet moves. The program must reach a Black choice on move 9.
start=xc2c4b8c6d1c2f7f5c2f5b7b5f5b5d7d6b5c6d6d5c4d5d8d5c6e8d5g2e8c8a8c8
echo "$start" |./layer cold.db 0 10 quiet >q
printf '%s\n' "${start}f1g2" |cmp - <(cut -f1 quiet/fringe)
echo "$start" |./layer cold.db 0 1 cutoff >c
[[ ! -s cutoff/raised && -s cutoff/omitted && $(cut -f2 c) == 0 ]]
echo "$start" |./layer cold.db 1 10 ply 0 >s
echo "$start" |cmp - <(cut -f1 ply/fringe)
if echo "${start}a1a1" |./layer cold.db 1 10 bad >b 2>bad.log;then exit 1;fi
# Reproduce the 24 witnesses from independent trees. The one missing
# history in this strategy still cannot count as a win for Black.
gzip -dc "$p/g4/a3.gz" >support
"$w/check" <support >sign
"$w/bits" <support |cmp - sign
"$w/book" cold.db add <support
cut -f1 sign >targets
./layer cold.db 0 1 present <targets >tab
cmp support present/used
awk '$2!=1||$4!=1{exit 1}END{if(NR!=24)exit 1}' tab
# The only move after 18.Rxd7 is ...Bxa3. All three legal captures
# then have Black wins in this small example. Test both signs.
gzip -dc "$p/g4/mini.gz" >children
"$w/check" <children >children.sign
"$w/bits" <children|cmp - children.sign
"$w/book" cold.db add <children
head -1 "$p/g4/forcing4" |./layer cold.db 0 100 anchored >report
"$w/check" <anchored/raised >anchored.sign
"$w/bits" <anchored/raised |cmp - anchored.sign
printf '%s\n' '-1' '1' |cmp - <(cut -f2 anchored.sign)
[[ $(cut -f2 report) == 1 && ! -s anchored/omitted && ! -s anchored/fringe ]]
echo 'Quiet layer and book tests passed'
