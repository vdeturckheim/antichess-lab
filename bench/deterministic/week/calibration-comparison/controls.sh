#!/usr/bin/env bash
set -euo pipefail
# Run inside a fresh scratch directory. Verify the archive before extracting paths.
w=$1
:>reference
for pair in d3:xd2d3 d4:xd2d4 e4:xe2e4 Nc3:xb1c3 Nf3:xg1f3 f4:xf2f4 h4:xh2h4;do
    printf '%s\t' "${pair#*:}" >>reference
    gzip -dc "${pair%:*}.json.gz" >>reference
done
for key in c2c4{d7d6,e7e5,b7b6,f7f5};do
    printf 'x%s\t' "$key" >>reference
    gzip -dc "$key.json.gz" >>reference
done
"$w/check" <reference >reference.sign
"$w/bits" <reference|cmp - reference.sign
awk '$2!=1{exit 1} END{if(NR!=11)exit 1}' reference.sign
gzip -dc b4-whole-tree.dag.gz >1.dag
echo 'xb2b4 1' |"$w/verify-dag" . >b4.sign
echo 'xb2b4 1' |"$w/verify-dag-bits" . |cmp - b4.sign
awk '$1!="xb2b4" || $2!=1 {exit 1}END{if(NR!=1)exit 1}' b4.sign
