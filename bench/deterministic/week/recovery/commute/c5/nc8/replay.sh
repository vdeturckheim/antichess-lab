#!/usr/bin/env bash
# Every line in this study starts with the same complete move history.
set -euo pipefail
export LC_ALL=C
[[ $# == 4 ]] || { echo 'usage: replay.sh WEEK_BIN POLICY_BIN WHITE_DAG_BIN NEW_DIRECTORY' >&2; exit 1; }
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
s=$(realpath "$2")
a=$(realpath "$3")
mkdir "$4"
cd "$4"
k=$(cat "$d/../history")
printf '%s\n' "${k%f8g7}a7a3b1a3e7c8g1f3" |cmp - "$d/history"
k=$(cat "$d/history")
echo "$k" | "$w/check" --positions | "$w/expand" | cut -f1 | sort >legal
gzip -dc "$d/wins.tsv.gz" >trees
"$w/check" <trees >sign
"$w/bits" <trees |cmp - sign
awk '$2!=1 || $3!=17{exit 1} {print $1}' sign|sort >verified
printf '%s\n' "${k}c8a7" "${k}c8e7" |cmp - verified
printf '%s\t1\n' "${k}c8b6" >manifest
zstd -qdc "$d/b6.zst" >1.dag
for engine in verify verifybits; do
    "$a/$engine" . <manifest |cmp - "$d/b6.sign"
done
echo "${k}c8b6" >>verified
zstd -qdc "$d/d6.zst" >policy
for engine in mail bits; do
    "$s/$engine" "${k}c8d6" <policy |cmp - "$d/d6.stats"
done
echo "${k}c8d6" >>verified
sort verified >closed
comm -13 legal closed|cmp - /dev/null
comm -23 legal closed >open
printf '%s\n' "${k}"{c7c6,f8e7,f8e8,f8f7,f8g7,f8g8} |cmp - open
echo '3 White wins and 1 White non-loss. 6 replies still open.'
