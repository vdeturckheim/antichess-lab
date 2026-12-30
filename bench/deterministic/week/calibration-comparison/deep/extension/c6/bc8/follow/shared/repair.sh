#!/usr/bin/env bash
# Reconstruct and repair the 25...h6 candidate from saved DFPN paths.
set -euo pipefail
[[ $# == 2 ]]||{ echo 'usage: repair.sh PILOT_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?Set WDL to the local table directories}"
here=$(cd "$(dirname "$0")"&&pwd)
p=$(realpath "$1")
mkdir "$2";cd "$2"
export PILOT_SIDE=white PILOT_SIGN=1 WDL_PIECES=5 PILOT_PRUNE=5 PILOT_DEFER_MISSING=1 PILOT_MERGE=first
unset PILOT_RESUME_MOVES PILOT_RESET_DEPTH PILOT_RESUME_PREFIX PILOT_DTZ_LOOKAHEAD
bash "$here/../build.sh" "$p" lower
bash "$here/build.sh" "$p" look
key=$(sed -n '8p' "$here/manifest"|cut -f1)
printf '%s\t1\n' "$key" >manifest
zstd -dc "$here/h6.plan.zst"|./lower 5 3 25000 >plan
rc=0
"$p/finish" "$key" plan 24000000 partial || rc=$?
[[ $rc == 2 && -s partial/prefix ]]
PILOT_RESUME_PREFIX=$PWD/partial/prefix "$p/finish" "$key" plan 43000000 draft
if "$p/white/verify" draft <manifest 2>risk;then
    echo 'expected the original draft to fail' >&2;exit 1
fi
grep -x 'quiet draw risk' risk
export PILOT_RESUME_MOVES=$PWD/draft/1.dag
./look "$key" plan 5000000 unchanged
cmp draft/1.dag unchanged/1.dag
PILOT_DTZ_LOOKAHEAD=1 ./look "$key" plan 5000000 candidate
zstd -dc "$here/8.zst"|cmp - candidate/1.dag
for v in verify verifybits;do
    "$p/white/$v" candidate <manifest |cmp - <(sed -n '8p' "$here/graph.tsv")
done
