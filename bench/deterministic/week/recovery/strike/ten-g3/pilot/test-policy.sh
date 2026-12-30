#!/usr/bin/env bash
# Use the same pinned 39 local files as test.sh --regenerate.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]]
p=$(cd "$(dirname "$0")" && pwd)
b=$(realpath "$1")
pol=$(realpath "$2")
mkdir "$3"
cd "$3"
bash "$p/pin.sh" example tables
export WDL="$PWD/tables" PILOT_SIDE=black PILOT_SIGN=1
unset POLICY_PREFIX PILOT_PRUNE D5_NO_SHARE
k=$(cut -c1-97 "$p/../../../forcing/g4/key")f1h3
run(){ bash "$p/run-policy.sh" "$b" "$pol" "$1" "$2" 4 2100000 "$3" 8 14 0; }
if run "$k" small 1;then exit 1;else [[ $? == 3 && ! -e small/verified ]];fi
run "$k" original 10000
printf '%s\tblack\tNONLOSS\n' "$k" |cmp - original/verified/result
head -c 2 original/verified/policy >prefix
POLICY_PREFIX="$PWD/prefix" run "$k" resumed 10000
cmp original/verified/policy resumed/verified/policy
printf '\377' >bad
if POLICY_PREFIX="$PWD/bad" run "$k" invalid 10000;then exit 1
else [[ $? == 3 && ! -e invalid/verified ]];fi
PILOT_SIGN=-1 run "${k}e6d5" replies 10000
printf '%s\tblack\tNONLOSS\n' "${k}e6d5" |cmp - replies/verified/result
PILOT_SIDE=white run "${k%????}g1h3c7c5" white 10000
printf '%s\twhite\tNONLOSS\n' "${k%????}g1h3c7c5" |cmp - white/verified/result
