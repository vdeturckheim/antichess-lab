#!/usr/bin/env bash
# Stage reusable public strategies only. The assembler validates each
# claimed move and proof from the initial board before accepting it.
set -euo pipefail
umask 077
export LC_ALL=C
[[ $# == 1 ]] || { echo "usage: prepare.sh NEW_DIRECTORY" >&2; exit 2; }
dest=$(realpath -m "$1")
[[ ! -e $dest && ! -L $dest ]]
root=$(cd "$(dirname "$0")"/../../../.. && pwd)
old=$root/bench/openhunt/results0
tmp=$(mktemp -d "$dest.XXXXXXXX")
trap 'rm -rf -- "$tmp"' EXIT
mkdir "$tmp/arms"
awk -F'\t' '$2=="black" {
    gsub(" ","",$4)
    if(length($4)==20 && index($4,"c2c4b7b5c4b5d7d6")==1) {
        if($1!~/^four\/[0-9]+[.]dag$/ || $4!~/^[a-h1-8]+$/ || seen[$4]++) exit 1
        print $1,"x"$4
        n++
    }
}END{if(n!=11) exit 1}' "$old/certificates.tsv" >"$tmp/legacy"
cut -d' ' -f1 "$tmp/legacy" >"$tmp/files"
tar -xzf "$old/proofs.tar.gz" -C "$tmp" -T "$tmp/files"
while read -r file key;do
    mv "$tmp/$file" "$tmp/arms/$key.dag"
done <"$tmp/legacy"
gzip -dc "$root/bench/c4root/f3.json.gz" >"$tmp/arms/xc2c4b7b5c4b5d7d6f2f3.json"
mv -T "$tmp/arms" "$dest"
