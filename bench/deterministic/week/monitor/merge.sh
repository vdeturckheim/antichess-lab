#!/usr/bin/env bash
# Resolve each "latest" once. Re-evaluate proofs, never sum worker counters.
set -euo pipefail
umask 077
export LC_ALL=C
if (( $#<3 ));then echo "usage: merge.sh MONITOR NEW_OUTPUT SNAPSHOT..." >&2;exit 2;fi
bin=$(realpath "$1")
dest=$(realpath -m "$2")
shift 2
[[ ! -e $dest && -x $bin ]]
snapshots=()
for source in "$@";do
    path=$(realpath "$source")
    (cd "$path";sha256sum -c --quiet --strict SHA256SUMS)
    snapshots+=("$path")
done
tmp=$(mktemp -d "$dest.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
"$bin" merge "${snapshots[@]}"
for path in "${snapshots[@]}";do
    (cd "$path";sha256sum -c --quiet --strict SHA256SUMS;sha256sum SHA256SUMS) >>inputs.sha256
done
awk 'END{exit NR!=229}' status.tsv
sha256sum inputs.sha256 roots.tsv status.tsv proofs.tsv closures.tsv >SHA256SUMS
cat roots.tsv
mv -T "$tmp" "$dest"
trap - EXIT
