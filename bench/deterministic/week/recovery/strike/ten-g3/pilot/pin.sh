#!/usr/bin/env bash
# Select the exact table set without copying or modifying any input.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || {
    echo "usage: pin.sh example|tables|levels|FILE.sha256 NEW_DIRECTORY" >&2; exit 1
}
: "${WDL:?Set WDL to the local antichess table directories}"
p=$(cd "$(dirname "$0")" && pwd)
case $1 in
    example|tables|levels) sum="$p/$1.sha256";;
    *.sha256) sum=$(realpath "$1");;
    *) echo 'expected a table set name or a .sha256 file' >&2;exit 1;;
esac
test -s "$sum"
mkdir -- "$2"
IFS=: read -r -a roots <<<"$WDL"
while read -r hash name; do
    [[ $hash =~ ^[0-9a-f]{64}$ ]] || exit 1
    [[ $name =~ ^[KQRBNP]+v[KQRBNP]+\.[gs]tb[zw]$ ]] || exit 1
    for dir in "${roots[@]}"; do
        if [[ -f $dir/$name ]]; then
            ln -s "$(realpath "$dir/$name")" "$2/$name"
            break
        fi
    done
    [[ -f $2/$name ]] || { echo "missing $name" >&2; exit 1; }
done <"$sum"
(cd "$2"; sha256sum -c --quiet "$sum")
