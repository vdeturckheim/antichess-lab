#!/usr/bin/env bash
set -euo pipefail
umask 077
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
out=$(realpath -m "$2")
mkdir "$out"
cd "$out"
k=xc2c4b8c6c4c5
gzip -dc "$p/shallow.gz" "$p/ep.gz" >trees
"$w/check" <trees >sign
"$w/bits" <trees |cmp - sign
echo "$k" |"$w/check" --positions|"$w/expand"|cut -f1 |sort >legal
awk 'length($1)==17{print $1}' sign |sort >white
comm -23 legal white >remaining
comm -13 legal white |cmp - /dev/null
printf '%s\n' "$k"{b7b5,b7b6,d7d5,d7d6,c6a5,c6b4,c6b8,c6e5} |sort |cmp - remaining
awk '$2!=1{exit 1}length($1)==17{a++}length($1)==21{b++}length($1)==25{c++}
    END{if(a!=14||b!=12||c!=6||NR!=32)exit 1}' sign
printf '%s\n' "$k"{b7b5,b7b6,d7d5,d7d6} >push
"$w/check" --positions <push |"$w/expand" |cut -f1 |sort >take
printf '%s\n' "$k"{b7b5c5b6,b7b6c5b6,d7d5c5d6,d7d6c5d6} |sort |cmp - take
"$w/check" --positions <take |"$w/expand"|sort >back
[[ $(wc -l <back) == 10 ]]
for sq in b d;do
    for rank in 5 6;do
        prefix=$k${sq}7$sq${rank}c5${sq}6
        grep "^$prefix" back |cut -f2- |sort >"$sq$rank.fen"
        grep "^$prefix" trees |cut -c22- |sort >"$sq$rank.trees"
    done
    cmp "${sq}5.fen" "${sq}6.fen"
    cmp "${sq}5.trees" "${sq}6.trees"
done
cut -f1 back |comm -23 - <(cut -f1 sign|sort) >gaps
printf '%s\n' "$k"{b7b5c5b6c7b6,b7b6c5b6c7b6,d7d5c5d6d8d6,d7d6c5d6d8d6} |sort |cmp - gaps
echo "14/22 White wins after Black's second move, 6/10 after pawn recaptures."
