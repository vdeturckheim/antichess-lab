#!/usr/bin/env bash
# Try three-piece exits first. A slot limit or a missing table yields no label.
set -euo pipefail
export LC_ALL=C PILOT_PRUNE=6 PILOT_SIDE=white PILOT_SIGN=1
[[ $# == 4 && $4 =~ ^[01]$ ]]
k=$(cd "$(dirname "$0")/.." && pwd)
w=$(realpath "$1")
pilot=$(realpath "$2")
mkdir "$3";cd "$3"
key=$(cat "$k/root")g3g4a5b4c3b4h8d8g4g5
echo "$key"|"$w/check" --positions|"$w/expand"|cut -f1|sort >legal
[[ $(wc -l <legal) == 26 ]]
grep -vx "${key}e7g6" legal >targets
[[ $(wc -l <targets) == 25 ]]
awk -v r="$4" '(NR-1)%2==r' targets >assigned
while read -r key;do
    [[ ! -f STOP ]] || break
    (( $(awk '/MemAvailable/{print $2}' /proc/meminfo)>46000000 )) || break
    move=${key: -4}
    rc=0
    bash "$k/../../pilot/run.sh" "$pilot" "$key" "$move" 3 6200000 1200000 16 4 >"$move.sign" 2>"$move.err" || rc=$?
    printf '%s\t%s\n' "$move" "$rc" >>timeline
done <assigned
