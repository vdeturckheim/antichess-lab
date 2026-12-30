#!/usr/bin/env bash
# Deterministic finite screen. No table lookup or network access.
set -euo pipefail
[[ $# == 2 ]] || { echo 'usage: discover.sh SPLIT NEW_DIR' >&2;exit 2; }
export LC_ALL=C WDL_PIECES=0
here=$(cd "$(dirname "$0")" && pwd)
split=$(realpath "$1")
mkdir "$2";cd "$2"
root=$(sed -n '2p' "$here/../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1
: >white
while read -r branch move cap pn dn reused expanded used proved open rest;do
    case $branch in
        branch) continue ;;
        s) key=$root$move ;;
        p) key=${root}a4d4c3d4$move ;;
        *) exit 1 ;;
    esac
    f=$branch.$move
    "$split" "$key" black "$cap" 14 4 1 "$f.gaps" >"$f.tree" 2>"$f.log"
    printf '%s\t%s\t%s\t%s\n' "$key" "$pn" "$dn" "$reused" |cmp - <(head -1 "$f.log")
    printf '%s,%s,%s,%s,%s\n' "$key" "$expanded" "$used" "$proved" "$open" |
        cmp - <(tail -1 "$f.log" |cut -d, -f1-5)
    if [[ ! -s "$f.gaps" ]];then cat "$f.tree" >>white;fi
done <"$here/screen.tsv"
zstd -dc "$here/white.zst" |cmp - white
