#!/usr/bin/env bash
# Saved streams only. Every claim must survive both legal-move generators.
set -euo pipefail
export LC_ALL=C
[[ $# == 1 ]] || { echo 'usage: replay.sh WHITE_DAG_BIN' >&2; exit 1; }
a=$(realpath "$1")
d=$(cd "$(dirname "$0")" && pwd)
t=$(mktemp -d)
trap 'rm -rf "$t"' EXIT
base=$(cat "$d/../root")
rd2=${base}g3g4a5b4c3b4h8d8g4g5e7g6e3e4h7h6g5h6g7h6c1h6d8d2
check(){
    local name=$1 k=$2
    local dir=$d/$name
    printf '%s\t1\n' "$k" >"$t/manifest"
    cmp "$t/manifest" "$dir/manifest"
    zstd -qdc "$dir/stream.zst" >"$t/1.dag"
    for b in verify verifybits;do
        "$a/$b" "$t" <"$t/manifest" >"$t/$b"
        cmp "$dir/sign.tsv" "$t/$b"
    done
    awk -v k="$k" '$1!=k||$2!=1{exit 1} END{if(NR!=1)exit 1}' "$t/verify"
    cat "$t/verify"
}
check nf4 "${rd2}h6d2g6f4"
check rd2 "$rd2"
