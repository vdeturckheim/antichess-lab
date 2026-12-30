#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo "usage: replay.sh WHITE_TOOLS FRESH_OUTPUT" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
v=$(realpath "$1")
mkdir "$2";cd "$2"
read -r _ row < <(sed -n 2p "$d/../../thirteen")
[[ $row == *d8h4 ]]
root=${row%d8h4}
zstd -qdc "$d/d7.zst" >common
mkdir arms
for move in d8d7 e8d7;do
    for first in c6d7 e6d7;do
        if [[ $first == c6d7 ]];then last=e6d7;else last=c6d7;fi
        # A single White decision before the forced Black recapture,
        # then the other White pawn captures the last piece on d7.
        { printf '%s\n' "$first" "$last";cat common; } >arms/1.dag
        printf '%s\t1\n' "$root$move" >arms/input
        "$v/verify" arms <arms/input >arms/sign
        "$v/verifybits" arms <arms/input |cmp - arms/sign
        awk -v k="$root$move" -v m="$first" '
            NF!=6 || $1!=k || $2!=1 {exit 1}
            {print m "\t" $0} END{if(NR!=1)exit 1}' arms/sign >>verified
    done
done
cat verified
cmp verified "$d/verified"
