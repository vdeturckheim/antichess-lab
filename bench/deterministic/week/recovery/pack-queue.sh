#!/usr/bin/env bash
# Pack only reproducible candidate lists in completed scout batches.
# The proof archive, checksums, and all active trials remain unchanged.
set -euo pipefail
umask 077
export LC_ALL=C
[[ $# == 1 ]] || { echo 'usage: pack-queue.sh POOL_DIRECTORY' >&2; exit 2; }
cd "$1"
pack(){
    (
        cd "$1"
        exec 9<.
        flock -x 9
        [[ -s COMPLETE && ! -L COMPLETE && -s candidates && ! -L candidates ]] || exit 0
        # The queue must be independent of the immutable receipt.
        awk '{print $2}' COMPLETE |cmp - <(printf '%s\n' result targets timing proofs.zst new.sign closed.sign)
        sha256sum --strict --quiet -c COMPLETE
        if [[ ! -e candidates.zst && ! -L candidates.zst ]];then
            tmp=$(mktemp .queue.XXXXXXXX)
            trap 'rm -f -- "$tmp"' EXIT
            zstd -q -T1 -2 -c candidates >"$tmp"
            zstd -qdc "$tmp" |cmp - candidates
            ln "$tmp" candidates.zst
        else
            [[ -f candidates.zst && ! -L candidates.zst ]]
            zstd -qdc candidates.zst |cmp - candidates
        fi
        sync candidates.zst .
        stat -c '%s' candidates candidates.zst |paste -sd $'\t'
        rm -- candidates
    )
}
for batch in batch.*;do
    [[ -d $batch && ! -L $batch && -s $batch/candidates ]] || continue
    pack "$batch"
done
