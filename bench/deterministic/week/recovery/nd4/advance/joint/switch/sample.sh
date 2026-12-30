#!/usr/bin/env bash
# Repeat a scout pass on its exact frozen history order. The service can
# produce different witnesses. Never take saved scores as proof.
set -euo pipefail
export LC_ALL=C SCOUT_PARENTS=0
[[ $# == 4 ]] || { echo 'usage: sample.sh BIN OWNER PASS NEW_DIR' >&2;exit 2; }
w=$(realpath "$1")
owner=$(realpath "$2")
s=$(cd "$(dirname "$0")" && pwd)
pass=$3
side=b
case $pass in
    first)    SCOUT_POLICY=bands128;   cap=830000,4600000;;
    second)   SCOUT_POLICY=negamax128; cap=610000;;
    third)    SCOUT_POLICY=material128;cap=14000000;;
    rival)    SCOUT_POLICY=counter128; cap=6100000;side=w;;
    hottest)  SCOUT_POLICY=negamax128; cap=4900000;;
    close)    SCOUT_POLICY=bands128;   cap=56000000;;
    gfive)    SCOUT_POLICY=bands128;   cap=133000000;;
    st5)      SCOUT_POLICY=bands128;   cap=4500000;;
    st6)      SCOUT_POLICY=bands128;   cap=43800000;;
    *) exit 2;;
esac
export SCOUT_POLICY
mkdir "$4";cd "$4"
gzip -dc "$s/logs/$pass.scores.gz"|cut -f1 >requests
"$w/check" --positions <requests|awk -v s="$side" '{print $0"\t"($3==s?1:-1)}' >tasks
"$w/scout" "$owner" "$w/check" "$w/bits" "$PWD/search" "$cap" <tasks
if [[ -s search/proofs.tsv ]];then
    "$w/check" <search/proofs.tsv >signs
    "$w/bits" <search/proofs.tsv |cmp - signs
fi
cat search/rounds.tsv
