#!/usr/bin/env bash
set -euo pipefail
export LC_ALL=C
[[ $# == 3 ]] || { echo 'usage: bash compare.sh TOOLS FIXTURES NEW_DIR' >&2;exit 2; }
tools=$(realpath "$1")
f=$(realpath "$2")
mkdir -- "$3";cd "$3"
printf 'side\thistories\ttrial\tmode\telapsed_s\tuser_s\tpeak_KiB\n' >times.tsv
for side in black white;do
    n=$(wc -l <"$f/$side.keys")
    i=0
    for mode in separate together together separate;do
        ((i+=1))
        prefix=$side.$i
        /usr/bin/time -o "$prefix.time" -f '%e\t%U\t%M' bash -euo pipefail -c '
            for v in array bits;do
                if [[ $1 == separate ]];then
                    while read -r k;do "$2/$4-$v" "$3/$4.dag" <<<"$k";done <"$3/$4.keys"
                else
                    "$2/$4-$v" "$3/$4.dag" <"$3/$4.keys"
                fi >"$5.$v"
                cmp "$5.$v" "$3/$4.expected"
            done' bash "$mode" "$tools" "$f" "$side" "$prefix"
        printf '%s\t%s\t%s\t%s\t%s\n' "$side" "$n" "$i" "$mode" "$(cat "$prefix.time")" >>times.tsv
    done
done
cat times.tsv
