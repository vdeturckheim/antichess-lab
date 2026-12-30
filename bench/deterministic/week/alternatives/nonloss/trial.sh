#!/usr/bin/env bash
# Check whether relaxing the requested outcome changes direct opening coverage.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
unset POLICY_SEED POLICY_PREFIX
[[ $# == 4 && $3 =~ ^[0-3]$ ]] ||
    { echo 'usage: trial.sh PILOT_BIN POLICY_BIN RANK NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
p=$d/../../recovery/strike/ten-g3/pilot
: "${WDL:?set absolute paths}"
engine=$(realpath "$1")
policy=$(realpath "$2")
mkdir "$4";cd "$4"
moves=(g2g4 c4c5 b2b4 d1c2 a2a3 d1b3 d1a4 d2d4)
for i in "$3" "$(($3+4))";do
    key=xc2c4b8c6${moves[i]}
    rc=0
    timeout -k10 160 bash "$p/run-policy.sh" "$engine" "$policy" "$key" "$key" 6 29500000 9500000 8 14 5 \
        >"$key.out" 2>"$key.err" ||rc=$?
    [[ $rc == 0 || $rc == 2 || $rc == 3 || $rc == 124 ]] || exit "$rc"
    [[ -s $key/seed.log ]]
    if [[ $rc == 0 ]];then
        printf '%s\tblack\tNONLOSS\n' "$key" |cmp - "$key/verified/result"
    elif [[ $rc == 2 ]];then
        grep -q 'no usable strategy' "$key/seed.log"
    fi
    printf '%s\t%s\t%s\t%s\t%s\n' "$3" "$key" "$rc" "$(head -1 "$key/seed.log")" "$(tail -1 "$key/seed.time")" >>results
done
touch COMPLETE
