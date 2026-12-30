#!/usr/bin/env bash
# Verify the exact history after 21...Ne7 by composing finite White strategies.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
mkdir "$3"
cd "$3"
root=$(cat "$d/../root")g3g4a5b4c3b4h8d8g4g5e7g6e3e4d8d2c1d2g6e7
[[ "$root" == xc2c4b8c6d1c2* && ${#root} == 169 ]]
bash "$d/replay.sh" "$white" >first.log & a=$!
bash "$d/after-a5/replay.sh" "$w" "$white" fan >fan.log & b=$!
bash "$d/later/replay.sh" "$w" "$white" late >late.log & c=$!
failed=0
for pid in "$a" "$b" "$c";do
    wait "$pid" || failed=1
done
((failed == 0))
# frontier.sh checks the 22nd through 25th moves against the first manifest
# and both sets of JSON proofs. The only gap must be exactly 25...a5.
cut -f1 "$d/sign.tsv" |cmp - <(cut -f1 "$d/manifest")
[[ $(wc -l <"$d/sign.tsv") == 18 && $(wc -l <late/closed) == 6 ]]
a5=${root}g5g6h7g6d2h6g7h6c4c5e7d5e4d5a7a5
echo "$a5" |cmp - late/open
cmp fan/screen/remaining late/base/remaining
# 26.Kxa5 is forced. All eleven legal replies must have witnesses.
[[ $(wc -l <fan/closed) == 11 && ! -s fan/open ]]
sort fan/closed |cmp - fan/legal
cat first.log late.log fan.log
printf '%s\t1\n' "$root" >white-win
cat white-win
