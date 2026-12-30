#!/usr/bin/env bash
# Repeat one archived service batch. Acceptance always requires replay.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0
[[ $# == 4 ]] || { echo 'usage: sample.sh BIN OWNER PASS NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
owner=$(realpath "$2")
s=$(cd "$(dirname "$0")" && pwd)
mkdir "$4";cd "$4"
pass=$3
side=b
case "$pass" in
    v) SCOUT_POLICY=bands128;slots=19700000;;
    top) SCOUT_POLICY=counter128;slots=490000;;
    mid) SCOUT_POLICY=bands128;slots=570000;;
    short) SCOUT_POLICY=material128;slots=10500000;;
    ab) SCOUT_POLICY=negamax128;slots=2650000;side=w;;
    ii) SCOUT_POLICY=bands128;slots=840000;;
    nj) SCOUT_POLICY=negamax128;slots=24800000;;
    sole) SCOUT_POLICY=bands128;slots=4600000;;
    qf) SCOUT_POLICY=negamax128;slots=2600000;;
    qq) SCOUT_POLICY=bands128;slots=46000000;;
    qc) SCOUT_POLICY=negamax128;slots=4800000;;
    qg) SCOUT_POLICY=bands128;slots=4600000;;
    bb2) SCOUT_POLICY=material128;slots=6100000;;
    zz) SCOUT_POLICY=counter128;slots=38000000;;
    wl) SCOUT_POLICY=negamax128;slots=7500000;side=w;;
    z) SCOUT_POLICY=counter128;slots=24500000;side=w;;
    last) SCOUT_POLICY=counter128;slots=12100000;side=w;;
    *) exit 2;;
esac
export SCOUT_POLICY
gzip -dc "$s/logs/$pass.scores.gz" |cut -f1 | "$w/check" --positions |
    awk -v s="$side" '{print $0"\t"($3==s?1:-1)}' >tasks
"$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/run" "$slots" <tasks
if [[ -s run/proofs.tsv ]];then
    "$w/check" <run/proofs.tsv >signs
    "$w/bits" <run/proofs.tsv |cmp - signs
fi
cat run/rounds.tsv
