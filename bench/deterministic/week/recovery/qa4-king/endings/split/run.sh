#!/usr/bin/env bash
# Repeat one worker's share of the four passes, or order the saved proposals.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=black PILOT_SIGN=1 PILOT_PRUNE=6 WDL_PIECES=6
umask 077
[[ $# == 4 && $2 =~ ^[0-3]$ && $4 =~ ^(pilot|merge|order)$ ]] ||
    { echo 'usage: run.sh PILOT_BIN RANK NEW_DIR pilot|merge|order' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
root=$(sed -n 4p "$d/../../f4.open")
bin=$(realpath "$1")
rank=$2
mkdir "$3";cd "$3"
if [[ $4 == pilot ]];then
    : "${WDL:?set absolute paths}"
    : >paths
    while read -r phase n key _;do
        [[ $key == "$root"* ]]
        case "$phase" in
            .)   args=(49000000 13 6);;
            g4)  args=(47300000 14 5);;
            fp)  args=(30600000 13 6);;
            xp1) args=(57500000 14 6);;
            *) exit 2;;
        esac
        name=$phase-$n
        rc=0
        timeout -k10 165 "$bin/pilot" "$key" 4 "${args[@]}" >"$name.plan" 2>"$name.log" ||rc=$?
        printf '%s\t%s %s %s %s\n' "$phase" "$n" "$key" "$rc" "$(head -1 "$name.log")" >>records
        if [[ $rc == 0 ]];then cat "$name.plan" >>paths;fi
    done <"$d/$rank.records"
    zstd -q paths -o paths.zst
else
    zstd -qdc "$d"/{0,1,2,3}.paths.zst >all
    [[ $(wc -l <all) == 9053 ]]
    case "$rank" in
        0) cp all plan;;
        1) tac all >plan; zstd -qdc "$d/../4/plan.zst" |cmp - plan;;
        2) sort all >plan;;
        3) sort -r all >plan;;
    esac
    if [[ $4 == merge ]];then
        export PILOT_MERGE=first
        bash "$d/../../../strike/ten-g3/pilot/complete.sh" "$bin" "$root" "$PWD/plan" 120000000 finish 0
    fi
fi
touch COMPLETE
