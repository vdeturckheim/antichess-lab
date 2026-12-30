#!/usr/bin/env bash
set -euo pipefail
[[ $# == 2 ]] || { echo "usage: replay.sh PILOT_BIN NEW_DIR" >&2; exit 2; }
export LC_ALL=C
here=$(cd "$(dirname "$0")" && pwd)
tools=$(realpath "$1")
mkdir "$2";cd "$2"
root=$(sed -n '2p' "$here/../../rh4/rooks")h8g8h4g4g8g4a2a4g4a4c1h1a4h4h1h4h7g5
i=0
for suffix in h4h1g5f3h1h4f3h4c3b2h4f3 c3d3c8d7h4h2g3h2d3c2g5e6 c3d3c8d7h4h2g3h2h5h6g5e6 c3d3c8d7h4h2g3h2d3d4e7e5 c3d3c8d7h4h2g3h2d3e3g5e4 c3d3c8d7h4h2g3h2d3e4g5e4 c3d3c8d7h4h3g5h3 c3d3c8d7h4h2g3h2d3e2h2h1n;do
    i=$((i+1))
    printf '%s\t1\n' "$root$suffix" >>manifest
    zstd -dc "$here/$i.zst" >"$i.dag"
done
for engine in verify verifybits; do
    "$tools/black/$engine" . <manifest >"$engine.tsv"
    cmp "$here/verified.tsv" "$engine.tsv"
done
awk -v n="$i" '$2!=-1{exit 1}END{if(NR!=n) exit 1}' verify.tsv
cat verify.tsv
