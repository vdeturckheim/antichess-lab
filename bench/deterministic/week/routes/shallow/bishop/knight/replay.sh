#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
unset JOIN_SELECT JOIN_COUNTER
[[ $# == 3 ]] || { echo "usage: replay.sh WEEK_TOOLS WHITE_TOOLS NEW_DIRECTORY" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=$(cd "$d/../../../.." && pwd)
repo=$(cd "$week/../../.." && pwd)
w=$(realpath "$1")
v=$(realpath "$2")
mkdir "$3"
cd "$3"
bash "$d/../replay.sh" "$w" "$v" earlier
g++ -O3 -I"$repo" -std=c++23 "$week/recovery/strike/ten-g3/pilot/ranks.cpp" -o ranks
for set in first second third;do
    bash "$d/check-set.sh" "$set" ./ranks "$v" "$set"
done
cat first/verified second/verified third/verified >verified

# Each child below is White to move. Include the earlier winning trees
# and DAGs from this replay, matching only exact, complete histories.
cat earlier/white.sign earlier/signs verified >all
read -r _ q <"$d/../../thirteen"
s=${q}f1h3c8h3h1g1h3a3b1a3
: >counts
: >missing
inspect(){
    local k=$1 label=$2
    echo "$k"|"$w/check" --positions|"$w/expand"|cut -f1 >"$label.moves"
    awk -v tag="$label" 'FILENAME==ARGV[1]{if($2!=1)exit 1;ok[$1]=1;next}
        $1 in ok{++n;next}
        {print tag,$1 >>"missing"}
        END{print tag,n,FNR}' all "$label.moves" >>counts
}
inspect "${s}h6g4g1g4" Ng4
inspect "${s}h6g4g1g4f8g7g4g7f7g7c1b2" Ng4-Bg7
inspect "${s}f8g7g1g7f7g7c1b2" Bg7
inspect "${s}h6g8g1g8f7g8d2d4" Ng8
inspect "${s}h6g8g1g8f7g8d2d4f8h6c1h6" Ng8-Bh6
cat counts
cmp "$d/counts" counts
cmp "$d/missing" missing
echo "PASS array and bitboard"
