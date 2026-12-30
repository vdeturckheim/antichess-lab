#!/usr/bin/env bash
# Check the same suffix after exchanging Kd3 Kd7 with Rh2 gxh2.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 ]] || { echo 'usage: transfer.sh WEEK_BIN SHARED_BIN REPLAY_DIR NEW_DIR' >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_SOURCE:-$here}
while [[ ! -f "$week/bridge/transpositions/check.sh" ]];do
    [[ $week != / ]] || exit 2
    week=$(dirname "$week")
done
week=$(realpath "$week")
w=$(realpath "$1");tools=$(realpath "$2");src=$(realpath "$3")/joined
mkdir "$4";cd "$4"
base=$(sed -n '2p' "$here/../../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4h1h4h7g5
a=${base}c3d3c8d7h4h2g3h2
b=${base}h4h2g3h2c3d3c8d7
printf '%s\t1\n' "${base}c3d3" |cmp - "$src/manifest"
"$w/join" "$a" /dev/null /dev/null extracted "$src/manifest" "$src" >gaps
test ! -s gaps
printf '%s\n' "$a" "$b" >keys
"$w/check" --positions <keys >positions
awk -F'\t' '{split($2,f," ");print f[5]}' positions |cmp - <(printf '0\n2\n')
bash "$week/bridge/transpositions/check.sh" "$tools" black extracted/1.dag <keys >shared.tsv
cut -f1 shared.tsv |cmp - keys
awk '$2!=-1{exit 1}END{if(NR!=2)exit 1}' shared.tsv

mkdir alternate
{ echo c8d7;cat extracted/1.dag; } >alternate/1.dag
printf '%s\t1\n' "${b%????}" >alternate/manifest
for checker in verify-dag verify-dag-bits;do
    "$w/$checker" alternate <alternate/manifest >"alternate/$checker.tsv"
done
cmp alternate/verify-dag.tsv alternate/verify-dag-bits.tsv
awk '$2!=1{exit 1}END{if(NR!=1)exit 1}' alternate/verify-dag.tsv
cat shared.tsv alternate/verify-dag.tsv
