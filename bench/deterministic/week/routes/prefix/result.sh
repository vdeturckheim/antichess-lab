#!/usr/bin/env bash
# Replay the small set of additional root certificates from the retry cohort.
set -euo pipefail
[[ $# == 1 ]] || { echo 'usage: result.sh TOOLS' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
for exe in check bits;do
    zstd -qdc "$d/wins.tsv.zst" | "$w/$exe" | cmp - "$d/wins.sign"
done
cat "$d/wins.sign"
