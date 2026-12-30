#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: test.sh GUIDED_DIR NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
g=$(realpath "$1")
mkdir -- "$2"
cd "$2"
ulimit -c 0
unset PILOT_RESUME_MOVES
export PILOT_SIGN=1 PILOT_SIDE=white PILOT_PRUNE=6 WDL_PIECES=4 PILOT_DEFER_MISSING=1
export PILOT_RESET_DEPTH=22 PILOT_PATH_LIMIT=511 PILOT_GUIDE=$PWD/guide PILOT_MODE=order
key=$(head -1 "$d/../tips.txt"|cut -c1-149)f7e8
reject() {
    if "$g/guided" "$key" 4 65536 13 4 >plan 2>log;then exit 1;fi
    grep -F "$1" log
}
echo x >guide
reject 'wrong guide root'
echo "${key}a1a8" >guide
reject 'illegal guide move'
printf '%s\n' "${key}h1g1" "${key}h1f1" >guide
reject 'conflicting guide choices'
echo "$key" >guide
reject 'empty or incomplete guide'
export PILOT_MODE=invalid
reject 'invalid guide mode'
