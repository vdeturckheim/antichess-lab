#!/usr/bin/env bash
# Rebuild the seven Ne4 seeds, both checkpoint prefixes and final policy.
set -euo pipefail
[[ $# == 3 ]]||{ echo 'usage: regenerate.sh PILOT_BIN POLICY_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?set WDL to table paths}"
here=$(cd "$(dirname "$0")"&&pwd)
pilot=$(realpath "$1")
policy=$(realpath "$2")
mkdir "$3";cd "$3"
export LC_ALL=C PILOT_PRUNE=6 WDL_PIECES=6 PILOT_SIDE=white PILOT_SIGN=1
bash "$here/../pawns/guard/build.sh" "$pilot" guard
bash "$here/../pawns/scout/fast.sh" "$policy" scout
bash "$here/../king/forest/build.sh" forest "$policy"
bash "$here/bulk.sh" "$policy" scout bulk
bash "$here/check.sh" forest checks
bash "$here/roots.sh" ne4 >keys
args=()
while read -r k;do
    m=${k: -4}
    case $m in
        c8d7|c8d8|e7e6) cap=15100000 ;;
        c8b7|c8b8) cap=95700000 ;;
        c8c7|f8h6) cap=96500000 ;;
        *) exit 1 ;;
    esac
    guard/guarded "$k" 4 "$cap" 14 4 >"$m.plan" 2>"$m.log"
    args+=("$k" "$m.plan")
done <keys
# A stopped proposal is an untrusted prefix. It has no outcome.
if forest/propose "${args[@]}" >prefix 2>prefix.log;then exit 1;fi
grep -qx budget prefix.log
if BULK_CAP=47000000 BULK_PREFIX=prefix bulk/propose "${args[@]}" >second 2>second.log;then exit 1;fi
grep -qx budget second.log
BULK_CAP=94500000 BULK_PREFIX=second bulk/propose "${args[@]}" >final 2>final.log
zstd -dc "$here/ne4.zst" |cmp - final
POLICY_STATES=94500000 bash "$here/quick.sh" ne4 checks replay
