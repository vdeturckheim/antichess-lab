#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh PILOT_BIN NEW_DIRECTORY' >&2; exit 2; }
p=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
mkdir -- "$2"
cd "$2"
for side in white black;do
    mkdir "$side"
    i=0
    case $side in
       white) moves=(b2b3 d1c2 b1a3); sign=1 ;;
       black) moves=(f2f4); sign=-1 ;;
    esac
    for m in "${moves[@]}";do
        i=$((i+1))
        key=xc2c4b7b5c4b5d7d6${m}c8h3g1h3g7g5h3g5d8d7
        printf '%s\t1\n' "$key" >>"$side/manifest"
        zstd -qdc "$d/$m.zst" >"$side/$i.dag"
    done
    for b in verify verifybits;do
        "$p/$side/$b" "$side" <"$side/manifest" >"$side/$b.tsv"
    done
    cmp "$side/verify.tsv" "$side/verifybits.tsv"
    awk -v n="$i" -v sign="$sign" 'NF!=6||$2!=sign{exit 1}END{if(NR!=n)exit 1}' "$side/verify.tsv"
    cat "$side/verify.tsv" >>actual.tsv
done
cmp "$d/verified.tsv" actual.tsv
cat actual.tsv
