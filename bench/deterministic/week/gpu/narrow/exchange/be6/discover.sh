#!/usr/bin/env bash
# Re-run the successful Black CPU proposals for one rank with local WDL files.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 && $2 =~ ^[0-3]$ ]]||{ echo 'usage: discover.sh PILOT_BIN RANK NEW_DIRECTORY' >&2;exit 2; }
: "${WDL:?supply colon-separated antichess table directories}"
d=$(cd "$(dirname "$0")" && pwd)
p=$(realpath "$d/../../../../recovery/strike/ten-g3/pilot")
bin=$(realpath "$1");rank=$2
mkdir "$3";cd "$3"
export PILOT_SIDE=black PILOT_SIGN=1
while read -r id key men slots steps profile scale stats;do
    export PILOT_PRUNE=5 WDL_PIECES=5 PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=14
    case $id in
        21h1c1|21h1g1)export PILOT_PRUNE=6 WDL_PIECES=6;;
        20b1d2)unset PILOT_DEFER_MISSING PILOT_RESET_DEPTH;;
    esac
    bash "$p/run.sh" "$bin" "$key" "$id" "$men" "$slots" "$steps" "$profile" "$scale"
    cmp <(printf '%s\t1\n' "$key") <(cut -f1,2 "$id/verified/sign")
    cat "$id/verified/sign" >>checked
done <"$d/rank$rank/parents.tsv"
touch VERIFIED
