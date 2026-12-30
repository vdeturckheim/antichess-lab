#!/usr/bin/env bash
# Start distinct jobs below the three candidate 5th moves.
set -euo pipefail
export LC_ALL=C
umask 077
[[ $# == 3 && $3 =~ ^[0-3]$ ]]
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
bash "$d/replay.sh" "$w" seed
mapfile -t list <seed/candidates
chain=d5a2a1a2c8g4a2a7
case $3 in
  0) k=${list[0]}$chain; suffix=a8a7;;
  1) k=${list[0]}$chain; suffix=g4e2;;
  2) k=${list[1]}$chain; suffix=a8a7;;
  3) k=${list[2]}; suffix=;;
esac
# The two ranks sharing a root start with distinct Black choices.
# Each search may replace its initial proposal after the first wave.
echo "${k#xc2c4b8c6}" >tracks
echo "$k$suffix" |"$w/check" --positions >start
"$w/book" checked.db add <seed/all
"$w/book" checked.db check
if [[ -n $suffix ]];then
    grep -Fxq "$k$suffix" seed/options7
    mkdir "$k"
    printf '%s\t0\n' "$k" "$k$suffix" >"$k/black.plan"
fi
touch PREPARED
