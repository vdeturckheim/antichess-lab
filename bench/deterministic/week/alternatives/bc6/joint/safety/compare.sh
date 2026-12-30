#!/usr/bin/env bash
# Matched memory experiment. Both methods reconstruct the identical policy
# prefix and must emit the previously verified Black policy byte for byte.
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: compare.sh POLICY_BIN FLAT_BIN NEW_DIR' >&2;exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
base=$(realpath "$1")
flat=$(realpath "$2")
export WDL=$(realpath "${WDL:?set WDL to the matching local tables directory}")
(cd "$WDL";sha256sum -c --quiet "$d/tables.sha256")
mkdir "$3"
cd "$3"
zstd -qdc "$d/black-seed.zst" >seed
zstd -qdc "$d/black.zst" >expected
head -c 4613315 expected >prefix
key=$(head -1 "$d/key")
printf 'trial\tmethod\tseconds\tpeak_KiB\n' >times.tsv
i=0
for method in base flat flat base;do
    ((++i))
    /usr/bin/time -f "$i\t$method\t%e\t%M" -o "$i.time" "${!method}/propose" \
        "$key" seed 10900000 8 prefix black >proposal 2>"$i.log"
    cmp proposal expected
    cat "$i.time" >>times.tsv
done
cat times.tsv
