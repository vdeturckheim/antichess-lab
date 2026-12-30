#!/usr/bin/env bash
# Recover all seven strategies below 18.Nc3 with native CPU search.
set -euo pipefail
export LC_ALL=C
unset D5_NO_SHARE BISHOP_FILTER
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
source "$p/keys.sh"
bash "$p/../../../alternatives/d5/build.sh" "$w/jobs" shared
./shared/split "$nc" white 133000000 13 4 8 frontier >initial
# The first policy closed five replies outright. Discard partial work
# beneath ...Ne5 and ...Nf8, then look for a different move in each.
awk -v k="$nc" 'length($1)==length(k)+4' initial >five
[[ $(wc -l <five) == 5 ]]
# Search every legal alternative for White under each of the two
# remaining moves. Each history starts with an empty local book.
for black in g6e5 g6f8; do
    printf '%s\n' "$nc$black" |"$w/check" --positions |"$w/expand" |cut -f1 >"$black.keys"
    [[ $(wc -l <"$black.keys") == 26 ]]
    "$w/survey" "$black.db" 4200000 16 4 0 <"$black.keys" >"$black.tsv" 2>"$black.log"
    "$w/check" <"$black.tsv" >"$black.sign"
    "$w/bits" <"$black.tsv" |cmp - "$black.sign"
    # After White moves, a loss for the side to move means a White win.
    # Keep the smallest verified certificate in this batch.
    awk '$2==-1' "$black.sign" |sort -k3,3n -k1,1 |awk 'NR==1 {print $1}' >best
    [[ -s best ]]
    awk 'NR==FNR {k=$1;next} $1==k' best "$black.tsv" >>two
done
cat five two |sort >moves
"$w/check" <moves >sign
"$w/bits" <moves |cmp - sign
gzip -dc "$p/moves.gz" |cmp - moves
bash "$p/replay.sh" "$w" joined
