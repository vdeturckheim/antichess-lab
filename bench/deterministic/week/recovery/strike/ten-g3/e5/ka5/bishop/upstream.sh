#!/usr/bin/env bash
# Replace a completed 21.Bxd2 search with the earlier Black decision
# after 19.g5. The former book is preserved in its original directory.
set -euo pipefail
export LC_ALL=C
umask 077
[[ $# == 5 ]]
k=$(cd "$(dirname "$0")/.." && pwd)
w=$(realpath "$1")
white=$(realpath "$2")
old=$(realpath "$3")
mkdir "$4";cd "$4"
end=$5
[[ $end =~ ^[0-9]+$ && $end -gt $EPOCHSECONDS ]]
root=$(cat "$k/root")g3g4a5b4c3b4h8d8g4g5
echo "${root}e7g6e3e4d8d2c1d2" |cmp - "$old/assigned"
echo "$root" >assigned
cut -c10- assigned >tracks
"$w/check" --positions <assigned >positions
awk '$3!="b"{exit 1}END{if(NR!=1)exit 1}' positions
bash "$k/bishop/replay.sh" "$white" accepted
# After verification, request an orderly checkpoint from the old worker.
touch "$old/STOP"
(
    flock -w 300 8
    sqlite3 -readonly "$old/checked.db" '.backup checked.db'
    "$w/book" checked.db check
) 8>>"$old/supervisor.lock"
touch PREPARED
echo "Prepared new search after 19.g5, deadline $end"
