#!/usr/bin/env bash
# Rebuild the entire White strategy after 16...f4 from its short DFPN plan.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: rebuild.sh PILOT_BIN NEW_DIRECTORY' >&2; exit 1; }
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1 WDL_PIECES=6
export PILOT_DEFER_MISSING=1 PILOT_RESET_DEPTH=10
unset PILOT_RESUME_MOVES PILOT_RESUME_PREFIX PILOT_MERGE
d=$(cd "$(dirname "$0")" && pwd)
p=$d/../../../../recovery/strike/ten-g3/pilot
bin=$(realpath "$1")
mkdir "$2"
cd "$2"
bash "$p/pin.sh" "$d/files.sha256" tables
export WDL=$PWD/tables
zstd -qdc "$d/plan.zst" >plan
key=$(cut -f1 "$d/manifest")
[[ "$key" == "$(cut -f1 "$d/request.tsv")" ]]
/usr/bin/time -o finish.time -f '%e %M %x' "$bin/finish-small" "$key" plan 78500000 proof >finish.tsv
cut -f1-4 finish.tsv |cmp - <(cut -f1-4 "$d/nk1.out")
zstd -qdc "$d/../nh6/white16.zst" |cmp - proof/1.dag
for v in verify verifybits; do
    /usr/bin/time -o "$v.time" -f '%e %M %x' "$bin/white/$v" proof <"$d/manifest" >"$v.tsv"
    cmp "$v.tsv" "$d/verify.tsv"
done
cat verify.tsv
