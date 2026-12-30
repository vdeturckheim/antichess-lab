#!/usr/bin/env bash
# Export verified strategies matching requested full UCI histories.
set -euo pipefail
umask 077
export LC_ALL=C
if [[ $# != 4 ]];then echo 'usage: lookup.sh MONITOR LANE KEYS NEW_OUTPUT' >&2;exit 2;fi
bin=$(realpath "$1")
lane=$(realpath "$2")
keys=$(realpath "$3")
dest=$(realpath -m "$4")
[[ -x $bin && -s $keys && ! -e $dest && "$dest/" != "$lane/"* ]]
tmp=$(mktemp -d "$dest.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
cd "$tmp"
cp "$keys" requests
"$bin" lookup "$lane" requests >health.tsv
sha256sum requests matches.tsv proofs.tsv unknown rejected.tsv offsets health.tsv >SHA256SUMS
wc -l proofs.tsv unknown rejected.tsv
mv -T "$tmp" "$dest"
trap - EXIT
