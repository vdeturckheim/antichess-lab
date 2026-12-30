#!/usr/bin/env bash
# Rerun one published comparison using a single serial lane.
set -euo pipefail
export LC_ALL=C
unset ALLOW_SINGLE
[[ $# == 4 ]] || { echo 'usage: repeat.sh TOOLS BIN SAMPLE NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
bin=$(realpath "$2")
case "$3" in
    public|live) cap=2110000 ;;
    deeper|blocked) cap=21100000 ;;
    recovery) cap=42200000 ;;
    *) echo 'unknown sample' >&2; exit 2 ;;
esac
sample=$d/$3.keys
mkdir "$4"
cd "$4"
bash "$d/sweep.sh" "$w" "$bin/split" "$sample" "$cap" raw all
bash "$d/verify.sh" "$w" "$bin/children" "$sample" checked raw
cut -f1-6,8- checked/verified >actual
cut -f1-6,8- "$d/$3.tsv" | cmp - actual
awk -f "$d/summary.awk" checked/verified
