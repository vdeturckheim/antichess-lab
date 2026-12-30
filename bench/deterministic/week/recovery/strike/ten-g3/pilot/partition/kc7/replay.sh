#!/usr/bin/env bash
# Compare both verifiers under the supplied full histories.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: replay.sh WHITE_BIN NEW_DIRECTORY' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2";cd "$2"
for i in 0 1;do
    k=$(cut -f1 "$d/request$i")
    if ((i==0));then
        [[ $k == *f7g7b8c7g7f6 ]]
        prefix=${k%g7f6}
    else
        [[ $k == "${prefix}g7g6" ]]
    fi
    printf '%s\t1\n' "$k" >>manifest
    zstd -qdc "$d/$((i+1)).zst" >"$((i+1)).dag"
    [[ $(head -1 "$((i+1)).dag") == e3e4 ]]
done
"$w/verify" . <manifest >sign
"$w/verifybits" . <manifest |cmp - sign
cut -f1,2 sign |cmp - manifest
cmp sign "$d/result.tsv"
cat sign
touch VERIFIED
