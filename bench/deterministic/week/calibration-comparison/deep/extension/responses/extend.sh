#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
d=$(cd "$(dirname "$0")"/../.. && pwd)
w=$(realpath "$1"); cd "$2"
test -e DONE
bash "$d/extension/responses/shortlist.sh" export/sign export/raw.tsv >best
cut -f1 best >focus
bash "$d/batch.sh" deep focus 12800000
for side in 0 1;do
    test ! -s "deep/$side.proofs"
    echo "$side $(cat deep/$side.time)" >>export/deep.time
done
sort -k1,1 -k3,3n -k5,5n deep/{0,1}.metrics |tr ' ' '\t' >export/deep.tsv
touch RECHECKED
