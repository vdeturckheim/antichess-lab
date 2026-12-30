#!/usr/bin/env bash
# Standalone proof first, then independently reassemble its pieces.
set -euo pipefail
export LC_ALL=C
unset JOIN_COUNTER JOIN_MATERIAL
p=$(cd "$(dirname "$0")" && pwd)
w=$(realpath "$1")
mkdir "$2"
cd "$2"
(cd "$p";sha256sum --quiet -c SHA256SUMS)
dual(){
    "$w/verify-dag" "$1" <"$2/manifest" >"$1/sign"
    "$w/verify-dag-bits" "$1" <"$2/manifest" |cmp - "$1/sign"
    cmp "$1/sign" "$2/sign"
}
mkdir root cuts
gzip -dc "$p/proof.gz" >root/1.dag
dual root "$p"
for i in 1 2 3; do gzip -dc "$p/cuts/$i.dag.gz" >"cuts/$i.dag";done
dual cuts "$p/cuts"
zstd -qdc "$p/evidence.zst" >evidence
"$w/check" <evidence >evidence.sign
"$w/bits" <evidence |cmp - evidence.sign
cmp evidence.sign "$p/evidence.sign"
: >graph
JOIN_SELECT=1 "$w/join" "$(cut -f1 "$p/manifest")" graph evidence joined "$p/cuts/manifest" cuts >gaps
[[ ! -s gaps ]]
dual joined "$p"
cmp joined/1.dag root/1.dag
cat root/sign
