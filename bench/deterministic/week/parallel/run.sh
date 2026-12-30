#!/usr/bin/env bash
# The timed search needs the private four-worker snapshots. Use replay.sh
# to check the published proofs independently without access to a worker.
set -euo pipefail
export LC_ALL=C
if (($#!=4));then
    echo "usage: bash run.sh BIN SEEDS PRIVATE_SNAPSHOT_DIR NEW_OUTPUT_DIR" >&2
    exit 1
fi
bin=$(realpath "$1")
seeds=$(realpath "$2")
snap=$(realpath "$3")
[[ -s $seeds && -s $snap/SHA256SUMS ]]
db=("$snap"/{0..3}.db)
for f in "${db[@]}";do [[ -s $f ]];done
(cd "$snap";sha256sum {0..3}.db |cmp - SHA256SUMS)
mkdir -- "$4"
cd "$4"
cp "$snap/SHA256SUMS" inputs.sha256
unset RETARGET
clocked(){
    local label=$1
    shift
    /usr/bin/time -a -o timing.tsv -f "$label\t%e\t%M" "$@"
}
check(){
    if [[ ! -s $1.tsv ]];then : >"$1.signs";return;fi
    "$bin/check" <"$1.tsv" >"$1.signs"
    "$bin/bits" <"$1.tsv" |cmp - "$1.signs"
}
lift(){
    local label=$1
    clocked "$label" "$bin/lift" "$seeds" "${db[@]}" <"$2" >"$label.tsv" 2>"$label.gaps"
    check "$label"
}
clocked direct "$bin/cross" "$seeds" "${db[@]}" >direct.tsv 2>direct.log
check direct
if [[ -s direct.tsv ]];then lift direct-parents direct.tsv;fi
clocked transfer env RETARGET=1 "$bin/cross" "$seeds" "${db[@]}" >transfer.tsv 2>transfer.log
check transfer
if [[ ! -s transfer.tsv ]];then echo "No accepted transfers";exit;fi
cp transfer.tsv leaves.tsv
lift parents leaves.tsv
prev=parents
for cap in 64000 192000 480000;do
    awk 'NF==5&&$4==1{print $5}' "$prev.gaps" |sort -u >"$cap.keys"
    [[ -s $cap.keys ]] || break
    clocked "finish-$cap" "$bin/finish" "$cap" <"$cap.keys" >"$cap.tsv" 2>"$cap.log"
    check "$cap"
    cat "$cap.tsv" >>leaves.tsv
    prev=parents-$cap
    lift "$prev" leaves.tsv
    tail -1 "$prev.gaps"
done
cat leaves.tsv "$prev.tsv" >final.tsv
check final
echo "Checked $(wc -l <final.signs) distinct histories"
gzip -n -c final.tsv >final.tsv.gz
