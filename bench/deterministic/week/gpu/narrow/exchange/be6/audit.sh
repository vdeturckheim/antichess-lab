#!/usr/bin/env bash
# Rebuild the earlier wins and this proof, then check all 21 legal moves.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]||{ echo 'usage: audit.sh WEEK_BIN WHITE_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
n=$(realpath "$d/../..")
pawn=$(realpath "$n/../../alternatives/bc6/pawn")
w=$(realpath "$1");white=$(realpath "$2")
mkdir "$3";cd "$3"
bash "$pawn/replay.sh" "$w" "$white" initial >initial.log
bash "$pawn/qc7/replay.sh" "$w" queen >queen.log
bash "$n/replay.sh" "$w" knight >knight.log
bash "$d/replay.sh" "$w" last >last.log
root=$(cut -c1-65 last/complete/sign)
echo "$root" |"$w/check" --positions |"$w/expand" |cut -f1 |sort >legal
awk -v k="$root" 'length($1)==69&&index($1,k)==1&&$2==1{print $1}' \
    initial/black.sign queen/wins knight/0.roll3/verify-dag last/complete/sign |sort >wins
[[ $(wc -l <legal) == 21 && $(wc -l <wins) == 20 ]]
echo "${root}d2c3" >open
cat wins open |sort |cmp - legal
echo '20/21'
cat open
touch VERIFIED
