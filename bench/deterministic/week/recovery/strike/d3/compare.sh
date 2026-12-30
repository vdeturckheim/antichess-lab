#!/usr/bin/env bash
# Run two variants per requested case, each with the same slots and profile.
set -euo pipefail
export LC_ALL=C QUIET=16
unset D5_NO_SHARE BISHOP_FILTER
(($#>=3 && $#<=4)) || { echo 'usage: compare.sh BIN BUILD NEW_DIR [NAME]' >&2; exit 2; }
p=$(cd "$(dirname "$0")" && pwd)
bin=$(realpath "$1")
tools=$(realpath "$2")
mkdir -- "$3"
cd -- "$3"
printf 'name\tvariant\texpansions\tslots_used\tkept\tgaps\tseconds\treplayed_root_nodes\n'
found=0
while read -r name test key side slots profile scale; do
    [[ -z ${4:-} || $4 == "$name" ]] || continue
    case "$test" in
        quiet) variants='base/split split' ;;
        wdl) [[ -n ${WDL:-} && -x $tools/wsplit ]] || continue
             export WDL_PIECES=6
             variants='split wsplit' ;;
        *) exit 1 ;;
    esac
    found=1
    for v in $variants; do
        tag=$name-${v//\//-}
        "$tools/$v" "$key" "$side" "$slots" "$profile" "$scale" 10 "$tag.gaps" \
            >"$tag.json.tsv" 2>"$tag.log"
        "$bin/check" <"$tag.json.tsv" >"$tag.signs"
        "$bin/bits" <"$tag.json.tsv" |cmp - "$tag.signs"
        # These keys contain only four-character moves.
        nodes=$(awk -v k="$key" -v s="$side" '
            $1==k {if($2!=(((length(k)-1)%8==0)==(s=="white")?1:-1)) exit 1; n=$3}
            END{print n+0}' "$tag.signs")
        tail -n1 "$tag.log"|awk -v n="$name" -v v="$v" -v r="$nodes" -F, \
            'BEGIN{OFS="\t"} NF!=6 {exit 1} {print n,v,$2,$3,$4,$5,$6,r}'
    done
done <"$p/cases.tsv"
((found))
