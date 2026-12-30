#!/usr/bin/env bash
# One sequential queue per rank. No WDL exit counts as a win.
set -euo pipefail
export LC_ALL=C PILOT_SIDE=white PILOT_SIGN=1 PILOT_PRUNE=6
: "${WDL:?local antichess table directories}"
[[ $# == 4 && $4 =~ ^[0-3]$ ]]
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
engine=$(realpath "$2")
mkdir "$3"
cd "$3"
bash "$p/frontier.sh" "$w" screen
awk -v rank="$4" '(NR-1)%4==rank' screen/remaining >assigned
run(){
    local key=$1 profile=$2 scale=$3 limit=$4 name=${1: -4}-$2-$3 rc=0
    if [[ -f ${1: -4}.verified ]];then return;fi
    if [[ -e STOP ]] || (( $(awk '/^MemAvailable:/{print $2}' /proc/meminfo) < 41000000 ));then return;fi
    bash "$p/../../../pilot/run.sh" "$engine" "$key" "$PWD/$name" 4 "$limit" 18000000 "$profile" "$scale" >"$name.sign" 2>"$name.err" || rc=$?
    printf '%s\t%s\t%s\t%s\n' "$EPOCHSECONDS" "$name" "$limit" "$rc" >>timeline
    if ((rc==0));then
        cmp "$name.sign" "$name/verified/sign"
        awk -v k="$key" '$1!=k||$2!=1{exit 1}END{if(NR!=1)exit 1}' "$name.sign"
        cp "$name.sign" "${1: -4}.verified"
    fi
}
for args in '16 4 124000000' '14 6 85000000' '13 10 112000000';do
    while read -r key;do run "$key" $args;done <assigned
done
touch COMPLETE
