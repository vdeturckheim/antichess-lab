#!/usr/bin/env bash
# Test exact move reuse on the nine unresolved third moves in the a3 checkpoint.
set -euo pipefail
export LC_ALL=C
[[ $# == 2 ]] || { echo 'usage: audit.sh WEEK_BIN NEW_DIR' >&2; exit 2; }
d=$(cd "$(dirname "$0")" && pwd)
week=${WEEK_SOURCE:-$(realpath "$d/../../..")}
week=$(realpath "$week")
repo=$(realpath "$week/../../..")
source_dir=$week/final/a3
w=$(realpath "$1")
mkdir "$2";cd "$2"
cc=( "${CXX:-g++}" -std=c++23 -O3 -I"$repo" )
"${cc[@]}" "$week/armsprint/census/tree.cpp" -o codec
"${cc[@]}" "$source_dir/extract.cpp" -o extract
"${cc[@]}" "$d/transfer.cpp" -o transfer
zstd -qdc "$source_dir/moves.zst" | ./codec decode >tree
"$w/check" <tree |cmp - "$source_dir/sig"
"$w/bits" <tree |cmp - "$source_dir/sig"
./extract <tree >children
"$w/check" <children >children.sig
"$w/bits" <children |cmp - children.sig
base=xc2c4b7b5c4b5d7d6
printf 'third\tcapture\tfragments\tverified_nodes\tstops\n' >audit.tsv
for m in a2a4 b1a3 b2b3 b2b4 b5b6 d1a4 d1c2 f2f4 g2g4;do
    echo "$base$m" |"$w/check" --positions |"$w/expand" |cut -f1 >legal
    if ! grep -Fxq "$base${m}c8h3" legal;then
        printf '%s\tillegal-Bh3\t-\t-\t-\n' "$m" >>audit.tsv
        continue
    fi
    for c in g1h3 g2h3;do
        out=$m.$c
        grep "^${base}a2a3c8h3$c" children |./transfer "$m" >"$out.tsv" 2>"$out.stop"
        nodes=0
        if [[ -s $out.tsv ]];then
            "$w/check" <"$out.tsv" >"$out.sig"
            "$w/bits" <"$out.tsv" |cmp - "$out.sig"
            nodes=$(awk '{n+=$3}END{print n+0}' "$out.sig")
        fi
        printf '%s\t%s\t%s\t%s\t%s\n' "$m" "$c" "$(wc -l <"$out.tsv")" "$nodes" "$(wc -l <"$out.stop")" >>audit.tsv
    done
done
cat audit.tsv
