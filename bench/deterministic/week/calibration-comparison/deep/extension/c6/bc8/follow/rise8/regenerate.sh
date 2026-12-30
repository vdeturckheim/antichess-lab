#!/usr/bin/env bash
# Rebuild candidate safety seeds and compare the resulting move stream.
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
bash "$here/../king/forest/build.sh" forest
bash "$here/../rise/bulk.sh" "$policy" scout bulk
bash "$here/../rise/check.sh" forest checks
bash "$here/../rise/roots.sh" ne8 |sed '5d;8d' >keys
args=()
while read -r k;do
    m=${k: -4}
    guard/guarded "$k" 4 78100000 14 4 >"$m.plan" 2>"$m.log"
    args+=("$k" "$m.plan")
done <keys
BULK_CAP=98000000 bulk/propose "${args[@]}" >final 2>final.log
zstd -dc "$here/six.zst" |cmp - final
POLICY_STATES=110000000 bash "$here/quick.sh" checks replay
