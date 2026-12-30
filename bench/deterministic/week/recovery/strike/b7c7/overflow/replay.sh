#!/usr/bin/env bash
# Replay one full-history certificate, then rebuild the three parents.
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
dual(){
    "$w/check" <"$1" >"$1.sign"
    "$w/bits" <"$1" |cmp - "$1.sign"
    cmp "$d/$1.sign" "$1.sign"
}
cut -f1 "$d/requests" |"$w/check" --positions |cmp - <(cut -f1,2 "$d/requests")
tail -1 "$d/requests" |cut -f1 |cmp - <(cut -f1 "$d/child.sign")
zstd -qdc "$d/child.zst" >child
dual child
cut -f1 "$d/ancestors.sign" >parents
"$w/combine" parents child >ancestors
dual ancestors
cat child.sign ancestors.sign
if [[ $# == 3 ]];then
    # Optional retry using a running service with at least 312M slots.
    SCOUT_PARENTS=0 SCOUT_POLICY=counter128 RESIDENT_SLOTS=320000000 \
        "$w/scout" "$3" "$w/check" "$w/bits" retry 39000000 <"$d/requests"
    "$w/check" <retry/proofs.tsv >retry.sign
    "$w/bits" <retry/proofs.tsv |cmp - retry.sign
    awk 'NR==FNR{k=$1;s=$2;next} $1==k && $2==s {hit++} END{exit hit!=1}' \
        child.sign retry.sign
    cat retry/rounds.tsv
fi
