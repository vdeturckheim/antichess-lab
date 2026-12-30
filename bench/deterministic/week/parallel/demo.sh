#!/usr/bin/env bash
# Two public donors exercise both the original and retargeted strategies.
# Proofs are inserted only in a fresh temporary database.
set -euo pipefail
export LC_ALL=C
unset RETARGET
bin=$(realpath "$1")
p=$(cd "$(dirname "$0")" && pwd)
tmp=$(mktemp -d)
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
gzip -dc "$p/data/donors.tsv.gz" >donors
verify(){
    "$bin/check" <"$1" >"$1.signs"
    "$bin/bits" <"$1" |cmp - "$1.signs"
}
verify donors
"$bin/book" example.db add <donors
"$bin/cross" "$p/seeds" example.db >direct 2>direct.log
RETARGET=1 "$bin/cross" "$p/seeds" example.db >adapted 2>adapted.log
verify direct
verify adapted
for mode in direct adapted;do head -2 "$mode.log";done
while read -r mode key source nodes;do
    awk -v k="$key" -v n="$nodes" '$1==k&&$2==1&&$3==n{ok=1}END{exit !ok}' adapted.signs
    awk -F'\t' -v source="$source" -v k="$key" '$1==source{print k "\t" $2}' donors >literal
    [[ -s literal ]]
    awk -F'\t' -v k="$key" '$1==k' adapted >result
    if [[ $mode == exact ]];then
        cmp literal result
        awk -F'\t' -v k="$key" '$1==k' direct|cmp - result
    elif [[ $mode == edited ]];then
        for check in check bits;do
            if "$bin/$check" <literal >discard 2>reason;then
                echo "invalid unmodified strategy accepted" >&2
                exit 1
            fi
        done
    else exit 1;fi
    echo "$mode $key $nodes"
done <"$p/data/examples"
