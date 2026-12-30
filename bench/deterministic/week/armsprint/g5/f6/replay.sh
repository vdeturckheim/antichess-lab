#!/usr/bin/env bash
# Replay the White plan from the full history including 12...f6.
set -euo pipefail
[[ $# == 2 || $# == 3 ]] || { echo 'usage: replay.sh WHITE_TOOLS NEW_DIR [PILOT]' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
key=$(cat "$d/../../nh6/key")g7g5h2h4g5h4f1h3c8h3g1h3f7f6
bin=$(realpath "$1")
if [[ $# == 3 ]];then pilot=$(realpath "$3");fi
mkdir "$2"
cd "$2"
printf '%s\t1\n' "$key" >manifest
zstd -qdc "$d/win.zst" >1.dag
for t in verify verifybits;do "$bin/$t" . <manifest |cmp - "$d/verify";done
awk -v k="$key" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' "$d/verify"
if [[ $# == 3 ]];then
    : "${WDL:?set an absolute table search path}"
    export PILOT_SIGN=1 PILOT_SIDE=white PILOT_PRUNE=5 WDL_PIECES=5
    export PILOT_RESET_DEPTH=14 PILOT_PATH_LIMIT=511 PILOT_DEFER_MISSING=1
    "$pilot/pilot" "$key" 5 68400000 14 4 >plan 2>log
    "$pilot/finish-small" "$key" plan 135000000 built >stats
    "$bin/verify" built <manifest >verified
    "$bin/verifybits" built <manifest |cmp - verified
    awk -v k="$key" '$1!=k||$2!=1||NF!=6{exit 1}END{if(NR!=1)exit 1}' verified
    cat verified
fi
cat "$d/verify"
