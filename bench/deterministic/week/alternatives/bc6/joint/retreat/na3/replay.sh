#!/usr/bin/env bash
# Verify the shared move stream from eight separately checked histories.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WEEK_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
mkdir cuts
zstd -qdc "$d/strategy.zst" >cuts/1.dag
test "$(head -n1 cuts/1.dag)" = d8d7
base=xc2c4b8c6b2b4c6b4d1a4b4a2a4a7a8a7a1a2a7a2c1b2a2b2e2e3b2d2e1d2c7c5d2c3d8c7b1a3c7h2h1h2d7d5
n=0
for capture in h2h7h8h7c4d5c5c4 c4d5c5c4h2h7h8h7;do
    for sacrifice in h7h3g1h3c8h3g2h3 c8h3g1h3h7h3g2h3;do
        for move in b1 c2;do
            k=${base}${capture}c3c4${sacrifice}e8d8a3${move}g8h6d5d6e7d6${move}a3
            ((n+=1))
            if ((n>1));then ln cuts/1.dag "cuts/$n.dag";fi
            printf '%s\t1\n' "$k" >>cuts/manifest
            awk -v k="$k" 'BEGIN{OFS="\t"}NR!=1||NF!=6||$2!=1{exit 1}{$1=k;print}' "$d/checked.tsv" >>expected
        done
    done
done
test "$(cut -f1 cuts/manifest |sort -u|wc -l)" = 8
head -1 expected |cmp - "$d/checked.tsv"
for v in verify-dag verify-dag-bits;do
    "$w/$v" cuts <cuts/manifest >"$v.tsv"
    cmp "$v.tsv" expected
done
echo '19.Na3 loses to Kd7 in eight tested histories.'
