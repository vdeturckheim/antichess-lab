#!/usr/bin/env bash
# Reconstruct nine four-piece handoffs and stitch a joint policy.
set -euo pipefail
[[ $# == 4 ]]||{ echo 'usage: regenerate.sh WEEK_BIN PILOT_BIN POLICY_BIN NEW_DIR' >&2;exit 2; }
: "${WDL:?set WDL to local table paths}"
here=$(cd "$(dirname "$0")"&&pwd)
bin=$(realpath "$1")
pilot=$(realpath "$2")
policy=$(realpath "$3")
mkdir "$4";cd "$4"
export LC_ALL=C WDL_PIECES=6 PILOT_PRUNE=6 PILOT_SIDE=white PILOT_SIGN=1
bash "$here/build.sh" "$pilot" tools
bash "$here/../../king/forest/build.sh" forest "$policy"
bash "$here/../paths.sh" "$bin" input
k7=$(head -1 input/b7.h6)
k8=$(head -1 input/b8.h6)
: >main
for king in a6 a7 a8 b6 b8 c6 c7 c8;do
    cap=15500000
    if [[ $king == a6 || $king == a7 ]];then cap=12500000;fi
    tools/guarded "${k7}h4h5b7${king}g1g5h6g5" 4 "$cap" 14 4 >"$king.plan" 2>"$king.log"
    cat "$king.plan" >>main
done
tools/guarded "${k8}h4h5b8b7g1g5h6g5" 4 15900000 14 4 >extra 2>extra.log
forest/propose "$k7" main "$k8" extra >policy 2>forest.log
zstd -dc "$here/h6.zst" |cmp - policy
bash "$here/replay.sh" "$bin" forest verify
