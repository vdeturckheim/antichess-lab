#!/usr/bin/env bash
# Optional deterministic trial. No external labels enter the certificates.
set -euo pipefail
[[ $# == 3 ]] || { echo 'usage: regenerate.sh PILOT_BIN POLICY_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?set WDL to local antichess tables}"
here=$(cd "$(dirname "$0")"&&pwd)
p=$(realpath "$1")
policy=$(realpath "$2")
mkdir "$3";cd "$3"
key=$(cat "$here/root")
export WDL_PIECES=6 PILOT_PRUNE=6 PILOT_SIDE=white PILOT_SIGN=1
bash "$here/cycles.sh" "$p" tool
tool/recurrent "$key" 4 1680000 14 4 >plan 2>plan.log
zstd -dc "$here/white-seed.zst"|cmp - plan
"$policy/propose" "$key" plan 3200000 8 /dev/null >white 2>white.log
zstd -dc "$here/white.zst"|cmp - white
for v in mail bits;do
    "$policy/$v" "$key" <white |cmp - "$here/white.stats"
done
export WDL_PIECES=5 PILOT_PRUNE=5 PILOT_SIDE=black
export PILOT_MERGE=first PILOT_DEFER_MISSING=1
mkdir wins
n=0
while read -r k sign;do
    n=$((n+1))
    child=${k}g6g5h4g5
    "$p/pilot" "$child" 3 2330000 14 4 >"$n.plan" 2>"$n.log"
    "$p/finish" "$child" "$n.plan" 1500000 "$n" >"$n.out" 2>"$n.finish"
    { echo g6g5;cat "$n/1.dag"; } >"wins/$n.dag"
    cmp "$here/wins/$n.dag" "wins/$n.dag"
done <"$here/manifest"
for v in verify verifybits;do
    "$p/black/$v" wins <"$here/manifest" |cmp - "$here/wins.tsv"
done
