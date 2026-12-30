#!/usr/bin/env bash
# Reconstruct 16.Kc3 with a fresh local tablebase installation.
set -euo pipefail
[[ $# == 3 ]] || { echo "usage: counter.sh TOOLS PILOT NEW_DIRECTORY" >&2; exit 2; }
: "${WDL:?set WDL to a colon-separated tablebase search path}"
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
bin=$(realpath "$2")
mkdir "$3"
cd "$3"
export PILOT_SIDE=black PILOT_SIGN=-1 PILOT_PRUNE=5 WDL_PIECES=5
export PILOT_PATH_LIMIT=511 PILOT_RESET_DEPTH=14 PILOT_DEFER_MISSING=1
key=$(cat "$d/counter/entry")
printf '%s\t1\n' "$key" >expected
measure() {
    local metric=$1
    shift
    /usr/bin/time -o "$metric.time" -f '%e %U %M %x' nice -n14 "$@"
}
measure p14 "$bin/pilot" "$key" 5 14700000 14 5 >p14.plan 2>p14.log
measure find "$bin/finish-small" "$key" p14.plan 88000000 built >stats 2>finish.log
measure verify "$w/verify-dag" built <expected >verify
measure verifybits "$w/verify-dag-bits" built <expected >verifybits
cmp verify verifybits
awk -v k="$key" 'NF!=6 || $1!=k || $2!=-1{exit 1} END{if(NR!=1)exit 1}' verify
zstd -q -5 -c built/1.dag >win.zst
cat verify
