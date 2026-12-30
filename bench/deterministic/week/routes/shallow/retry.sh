#!/usr/bin/env bash
# Regenerate the largest new donor's critical child with prefix filtering.
set -euo pipefail
[[ $# == 3 ]] || { echo "usage: retry.sh WEEK_TOOLS REPLAY_OUTPUT NEW_DIRECTORY" >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
last=$(realpath "$2")
mkdir "$3"
cd "$3"
bash "$d/../merge/nf3/next/build.sh" "$w" bin
read -r _ side cap profile scale cut key _ < <(awk '$1=="x1"{print}' "$d/search.tsv")
bin/split "$key" "$side" "$cap" "$profile" "$scale" "$cut" pending >out 2>timing
[[ ! -s pending ]]
"$w/check" <out >sign
"$w/bits" <out | cmp - sign
awk -v k="$key" '$1==k' "$d/expected.sign" | cmp - sign
"$last/decoder" encode <out >proof
zstd -qdc "$d/trees.zst" | awk -v k="$key" '$1==k' | cmp - proof
cat timing sign
