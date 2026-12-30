#!/usr/bin/env bash
# Select the exact table set without copying or modifying any input.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 && ( $1 == example || $1 == tables || $1 == levels ) ]] || {
    echo "usage: pin.sh example|tables|levels NEW_DIRECTORY" >&2; exit 1
}
: "${WDL:?Set WDL to the local antichess table directories}"
p=$(cd "$(dirname "$0")" && pwd)
sum="$p/$1.sha256"
mkdir -- "$2"
IFS=: read -r -a roots <<<"$WDL"
while read -r hash name; do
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
