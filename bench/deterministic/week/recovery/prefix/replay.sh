#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
for name in first kc2 plain aware;do
    awk 'NR!=1||$2!=1{exit 1}{print $1 "\t1"}' "$p/$name.sign" >manifest
    zstd -qdc "$p/$name.zst" >1.dag
    "$w/verify-dag" . <manifest >sign
    "$w/verify-dag-bits" . <manifest |cmp - sign
    cmp "$p/$name.sign" sign
    printf '%s\t' "$name"
    cut -f2- sign
done
cut -f1 "$p/kc2.sign"|cmp - <(cut -f1 "$p/plain.sign")
cut -f1 "$p/aware.sign"|cmp - <(cut -f1 "$p/plain.sign")
